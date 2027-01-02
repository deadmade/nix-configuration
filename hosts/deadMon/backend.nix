{
  config,
  pkgs,
  lib,
  utils,
  vars,
  ...
}: let
  pushUser = "alloy";
  nasApi = "https://${vars.homelab.nas.ip}:446/graphql";
  scrutinyApi = "http://${vars.homelab.nas.ip}:8081/api/summary";
  irmc = vars.homelab.bmc.ip;
  irmcUser = vars.homelab.bmc.username;
  grafanaCred = name: "$__file{/run/credentials/grafana.service/${name}}";

  unraidQuery = builtins.toJSON {
    query = "{ array { state capacity { kilobytes { free used total } } disks { name device status temp size fsSize fsFree fsUsed numErrors type isSpinning } parities { name device status temp size numErrors isSpinning } caches { name device status temp size fsSize fsFree fsUsed numErrors } parityCheckStatus { status progress errors running } } docker { containers { names state autoStart created } } }";
  };
  # json_exporter 0.8 can't map strings to numbers, so states (array, disk,
  # container) are labels on metrics that always carry a number. A state
  # change starts a new series; the old one goes stale after 5 minutes.
  disk = role: path: labels: values: {
    name = "unraid_disk";
    type = "object";
    inherit path values;
    labels =
      {
        inherit role;
        disk = "{.name}";
        device = "{.device}";
      }
      // labels;
  };
  disks = role: path: [
    # status: DISK_OK, DISK_DSBL, DISK_NP, ... (Unraid's ArrayDiskStatus).
    (disk role path {status = "{.status}";} {size_kilobytes = "{.size}";})
    (disk role path {} {
      temp_celsius = "{.temp}";
      errors = "{.numErrors}";
    })
  ];
  # Parity disks have no filesystem. The second device of a cache pool reports
  # null; json_exporter logs that once per scrape and skips the series
  # (jsonpath filters fail on null).
  filesystems = role: path:
    disk role path {} {
      fs_size_kilobytes = "{.fsSize}";
      fs_free_kilobytes = "{.fsFree}";
    };
  jsonExporterConfig = pkgs.writeText "json-exporter.yml" (builtins.toJSON {
    modules = {
      unraid = {
        method = "POST";
        headers."Content-Type" = "application/json";
        body.content = unraidQuery;
        http_client_config = {
          tls_config.insecure_skip_verify = true;
          http_headers.x-api-key.files = ["/run/credentials/json-exporter.service/unraid-api-key"];
        };
        metrics =
          [
            {
              # state: STARTED, STOPPED, ...
              name = "unraid_array_kilobytes";
              type = "object";
              path = "{.data.array}";
              labels.state = "{.state}";
              values = {
                free = "{.capacity.kilobytes.free}";
                used = "{.capacity.kilobytes.used}";
                total = "{.capacity.kilobytes.total}";
              };
            }
          ]
          ++ disks "data" "{.data.array.disks[*]}"
          ++ disks "parity" "{.data.array.parities[*]}"
          ++ disks "cache" "{.data.array.caches[*]}"
          ++ [
            (filesystems "data" "{.data.array.disks[*]}")
            (filesystems "cache" "{.data.array.caches[*]}")
            {
              name = "unraid_parity_check";
              type = "object";
              path = "{.data.array.parityCheckStatus}";
              labels.status = "{.status}";
              values.progress_percent = "{.progress}";
            }
            {
              # state: RUNNING, EXITED, PAUSED, ...
              name = "unraid_container";
              type = "object";
              path = "{.data.docker.containers[*]}";
              labels = {
                container = "{.names[0]}";
                autostart = "{.autoStart}";
                state = "{.state}";
              };
              values.created_timestamp_seconds = "{.created}";
            }
          ];
      };
      scrutiny.metrics = [
        {
          name = "scrutiny_device";
          type = "object";
          # summary is a map keyed by WWN; [*] only walks arrays.
          path = "{.data.summary.*}";
          labels = {
            device = "{.device.device_name}";
            model = "{.device.model_name}";
          };
          values = {
            # 0 passed; bit 1 SMART failed, bit 2 Scrutiny's failure model.
            status = "{.device.device_status}";
            temp_celsius = "{.smart.temp}";
            power_on_hours = "{.smart.power_on_hours}";
          };
        }
      ];
    };
  });

  alloyConfig = ''
    prometheus.exporter.unix "deadmon" { }

    prometheus.exporter.self "alloy" { }

    prometheus.exporter.blackbox "nas" {
      config = "{ modules: { icmp: { prober: icmp }, https: { prober: http, http: { tls_config: { insecure_skip_verify: true } } } } }"
      target {
        name    = "nas-ping"
        address = "${vars.homelab.nas.ip}"
        module  = "icmp"
      }
      target {
        name    = "nas-https"
        address = "https://${vars.homelab.nas.ip}:446"
        module  = "https"
      }
    }

    discovery.relabel "local" {
      targets = array.concat(
        prometheus.exporter.unix.deadmon.targets,
        prometheus.exporter.self.alloy.targets,
      )
      rule {
        target_label = "instance"
        replacement  = "deadmon"
      }
    }

    prometheus.scrape "local" {
      targets    = discovery.relabel.local.output
      forward_to = [prometheus.remote_write.local.receiver]
    }

    // The exporter names each probe job "integrations/blackbox/<target>";
    // make that job="blackbox", instance="<target>".
    discovery.relabel "blackbox" {
      targets = prometheus.exporter.blackbox.nas.targets
      rule {
        source_labels = ["job"]
        regex         = "integrations/blackbox/(.+)"
        target_label  = "instance"
      }
      rule {
        target_label = "job"
        replacement  = "blackbox"
      }
    }

    prometheus.scrape "blackbox" {
      targets    = discovery.relabel.blackbox.output
      job_name   = "blackbox"
      forward_to = [prometheus.remote_write.local.receiver]
    }

    prometheus.scrape "nas_api" {
      targets = [
        {"__address__" = "127.0.0.1:7979", "__param_module" = "unraid", "__param_target" = "${nasApi}", "job" = "unraid", "instance" = "${vars.homelab.nas.instance}"},
        {"__address__" = "127.0.0.1:7979", "__param_module" = "scrutiny", "__param_target" = "${scrutinyApi}", "job" = "scrutiny", "instance" = "${vars.homelab.nas.instance}"},
      ]
      metrics_path    = "/probe"
      scrape_interval = "60s"
      scrape_timeout  = "30s"
      forward_to      = [prometheus.remote_write.local.receiver]
    }

    prometheus.scrape "irmc" {
      targets = [
        {"__address__" = "127.0.0.1:9290", "__param_module" = "irmc", "__param_target" = "${irmc}", "job" = "ipmi", "instance" = "${vars.homelab.bmc.instance}"},
      ]
      metrics_path    = "/ipmi"
      scrape_interval = "60s"
      scrape_timeout  = "30s"
      forward_to      = [prometheus.remote_write.local.receiver]
    }

    prometheus.scrape "varta" {
      targets = [
        {"__address__" = "127.0.0.1:9611", "job" = "varta", "instance" = "${vars.homelab.battery.instance}"},
      ]
      scrape_interval = "30s"
      scrape_timeout  = "20s"
      forward_to      = [prometheus.remote_write.local.receiver]
    }

    prometheus.remote_write "local" {
      endpoint {
        url = "http://127.0.0.1:9090/api/v1/write"
      }
    }

    // Talos' service and kernel logs: JSON lines over TCP (machine.logging).
    // tcplog is experimental, hence --stability.level=experimental.
    otelcol.receiver.tcplog "talos" {
      listen_address = "0.0.0.0:6050"
      output {
        logs = [otelcol.exporter.loki.talos.input]
      }
    }

    otelcol.exporter.loki "talos" {
      forward_to = [loki.process.talos.receiver]
    }

    // The exporter wraps each line as {"body": "<talos json>"}.
    loki.process "talos" {
      stage.json {
        expressions = { body = "" }
      }
      stage.json {
        source      = "body"
        expressions = { msg = "msg", service = "\"talos-service\"", level = "\"talos-level\"", ts = "\"talos-time\"" }
      }
      stage.timestamp {
        source = "ts"
        format = "RFC3339Nano"
      }
      stage.labels {
        values = { service = "", level = "" }
      }
      // The audit log names every file written to network storage, and every
      // Grafana login can read Loki. `talosctl logs auditd` still shows it.
      stage.match {
        selector = "{service=\"auditd\"}"
        action   = "drop"
      }
      stage.label_drop {
        values = ["exporter"]
      }
      stage.static_labels {
        values = { job = "talos", host = "${vars.homelab.clusterLogHostLabel}" }
      }
      stage.output {
        source = "msg"
      }
      forward_to = [loki.write.local.receiver]
    }

    loki.write "local" {
      endpoint {
        url = "http://127.0.0.1:3100/loki/api/v1/push"
      }
    }
  '';
in {
  # Pushes come in here, behind basic auth with the shared push password, to
  # Prometheus (remote write, OTLP) or Loki (push API, OTLP logs) on localhost.
  # The one exception is Talos' unauthenticated log stream on 6050, which the
  # firewall accepts only from the cluster nodes (config.nix).
  services.nginx = {
    enable = true;
    recommendedProxySettings = true;
    virtualHosts.push = {
      listen = [
        {
          addr = "0.0.0.0";
          port = 8080;
        }
      ];
      extraConfig = ''
        auth_basic "deadMon push";
        auth_basic_user_file /run/deadmon-push/htpasswd;
        client_max_body_size 20m;
      '';
      locations = {
        "/api/v1/write".proxyPass = "http://127.0.0.1:9090";
        "/api/v1/otlp/".proxyPass = "http://127.0.0.1:9090";
        "/loki/api/v1/push".proxyPass = "http://127.0.0.1:3100";
        "/otlp/v1/logs".proxyPass = "http://127.0.0.1:3100";
        "/".return = "404";
      };
    };
  };

  systemd.services.deadmon-push-htpasswd = {
    description = "htpasswd for deadMon's push proxy";
    wantedBy = ["nginx.service"];
    before = ["nginx.service"];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      LoadCredential = ["push-password:/run/secrets/push-password"];
      RuntimeDirectory = "deadmon-push";
      RuntimeDirectoryMode = "0750";
      RuntimeDirectoryPreserve = true;
      Group = "nginx";
      UMask = "0027";
    };
    script = ''
      hash="$(${lib.getExe pkgs.openssl} passwd -apr1 -stdin < "$CREDENTIALS_DIRECTORY/push-password")"
      printf '%s:%s\n' ${pushUser} "$hash" > /run/deadmon-push/htpasswd
    '';
  };

  services.prometheus = {
    enable = true;
    listenAddress = "127.0.0.1";
    port = 9090;
    retentionTime = "395d";
    extraFlags = [
      "--web.enable-remote-write-receiver"
      "--web.enable-otlp-receiver"
      "--storage.tsdb.retention.size=50GB"
    ];
    globalConfig.scrape_interval = "30s";
    scrapeConfigs = [
      {
        job_name = "prometheus";
        static_configs = [{targets = ["127.0.0.1:9090"];}];
      }
      {
        job_name = "loki";
        static_configs = [{targets = ["127.0.0.1:3100"];}];
      }
      {
        job_name = "alertmanager";
        static_configs = [{targets = ["127.0.0.1:9093"];}];
      }
    ];
  };

  services.loki = {
    enable = true;
    configuration = {
      auth_enabled = false;
      server = {
        http_listen_address = "127.0.0.1";
        http_listen_port = 3100;
        grpc_listen_address = "127.0.0.1";
        grpc_listen_port = 9095;
      };
      common = {
        path_prefix = "/var/lib/loki";
        replication_factor = 1;
        ring = {
          instance_addr = "127.0.0.1";
          kvstore.store = "inmemory";
        };
        storage.filesystem = {
          chunks_directory = "/var/lib/loki/chunks";
          rules_directory = "/var/lib/loki/rules";
        };
      };
      schema_config.configs = [
        {
          from = "2026-12-01";
          store = "tsdb";
          object_store = "filesystem";
          schema = "v13";
          index = {
            prefix = "index_";
            period = "24h";
          };
        }
      ];
      limits_config = {
        retention_period = "720h";
        allow_structured_metadata = true;
        # The limit applies per 1h query split, before topk; top-N panels pass the default 500.
        max_query_series = 5000;
      };
      # gRPC listens on loopback only; without this the frontend advertises
      # the first interface address and queriers can never answer it.
      frontend.address = "127.0.0.1";
      compactor = {
        working_directory = "/var/lib/loki/compactor";
        retention_enabled = true;
        delete_request_store = "filesystem";
      };
      analytics.reporting_enabled = false;
    };
  };

  environment.etc."alloy/config.alloy".text = alloyConfig;
  services.alloy = {
    enable = true;
    extraFlags = [
      "--stability.level=experimental"
      "--server.http.listen-addr=127.0.0.1:12345"
      "--disable-reporting"
    ];
  };
  # The module's own check runs `alloy validate` without extraFlags, so it
  # rejects the experimental tcplog receiver; check with the flag instead.
  services.alloy.checkConfig = false;
  system.checks = [
    (pkgs.runCommand "alloy-config-checked" {nativeBuildInputs = [config.services.alloy.package];} ''
      alloy validate --stability.level=experimental ${pkgs.writeText "config.alloy" alloyConfig}
      touch $out
    '')
  ];
  # ICMP probes to the NAS.
  systemd.services.alloy.serviceConfig.AmbientCapabilities = ["CAP_NET_RAW"];

  # ipmi_exporter takes the password only inline, so the config is written at
  # start from the credential.
  systemd.services.ipmi-exporter = {
    description = "Reads the hypervisor's iRMC over IPMI for Prometheus";
    wantedBy = ["multi-user.target"];
    after = ["network-online.target"];
    wants = ["network-online.target"];
    script = ''
      # IPMI 2.0 passwords have at most 20 characters; the iRMC keeps only
      # the first 20 of a longer one, and freeipmi refuses anything longer.
      pass="$(< "$CREDENTIALS_DIRECTORY/irmc-password")"
      pass="''${pass:0:20}"
      printf '%s' "$pass" | ${lib.getExe pkgs.jq} -Rs --arg user ${irmcUser} '{modules: {irmc: {
        user: $user, pass: ., driver: "LAN_2_0", privilege: "user", timeout: 5000,
        collectors: ["bmc", "ipmi", "dcmi", "chassis"]}}}' > "$RUNTIME_DIRECTORY/config.yml"
      exec ${lib.getExe pkgs.prometheus-ipmi-exporter} \
        --config.file="$RUNTIME_DIRECTORY/config.yml" \
        --freeipmi.path=${pkgs.freeipmi}/bin \
        --web.listen-address=127.0.0.1:9290
    '';
    serviceConfig = {
      DynamicUser = true;
      RuntimeDirectory = "ipmi-exporter";
      RuntimeDirectoryMode = "0700";
      UMask = "0077";
      LoadCredential = ["irmc-password:/run/secrets/irmc-password"];
      Restart = "always";
      RestartSec = "30s";
    };
  };

  systemd.services.json-exporter = {
    description = "Reads the Unraid API and Scrutiny for Prometheus";
    wantedBy = ["multi-user.target"];
    after = ["network-online.target"];
    wants = ["network-online.target"];
    serviceConfig = {
      ExecStart = "${lib.getExe pkgs.prometheus-json-exporter} --config.file=${jsonExporterConfig} --web.listen-address=127.0.0.1:7979";
      DynamicUser = true;
      LoadCredential = ["unraid-api-key:/run/secrets/unraid-api-key"];
      Restart = "always";
    };
  };

  systemd.services.varta-exporter = {
    description = "Reads the VARTA battery's web data for Prometheus";
    wantedBy = ["multi-user.target"];
    after = ["network-online.target"];
    wants = ["network-online.target"];
    serviceConfig = {
      ExecStart = utils.escapeSystemdExecArgs [
        (lib.getExe (pkgs.writers.writePython3Bin "varta-exporter" {} (builtins.readFile ./varta-exporter.py)))
        "--target=https://${vars.homelab.battery.ip}"
        "--username=${vars.homelab.battery.username}"
        "--cert-sha256=${vars.homelab.battery.certSha256}"
        "--web.listen-address=127.0.0.1:9611"
      ];
      DynamicUser = true;
      LoadCredential = ["varta-password:/run/secrets/varta-password"];
      Restart = "always";
      RestartSec = "30s";
    };
  };

  services.grafana = {
    enable = true;
    # Grafana 13 no longer bundles the Prometheus and Loki datasources; it
    # downloads them at start. Pin them from nixpkgs and turn that off.
    # Business Charts (Apache ECharts) draws the solar dashboard's calendars;
    # it is signed by Grafana Labs, so no unsigned-plugin exception is needed.
    declarativePlugins = with pkgs.grafanaPlugins; [prometheus loki volkovlabs-echarts-panel];
    settings = {
      server = {
        http_addr = "0.0.0.0";
        http_port = 3000;
      };
      security = {
        admin_user = "admin";
        admin_password = grafanaCred "admin-password";
        secret_key = grafanaCred "secret-key";
      };
      analytics.reporting_enabled = false;
      plugins.preinstall_disabled = true;
    };
    provision = {
      enable = true;
      datasources.settings.datasources = [
        {
          name = "Prometheus";
          uid = "prometheus";
          type = "prometheus";
          url = "http://127.0.0.1:9090";
          isDefault = true;
        }
        {
          name = "Loki";
          uid = "loki";
          type = "loki";
          url = "http://127.0.0.1:3100";
        }
      ];
    };
  };
  systemd.services.grafana.serviceConfig = {
    LoadCredential = [
      "admin-password:/run/secrets/grafana-admin-password"
      "secret-key:/run/secrets/grafana-secret-key"
    ];
    # admin_password only seeds a new database, so later rotations are applied here.
    ExecStartPre = let
      grafana = config.services.grafana.package;
      # The module keeps its config.ini private; it is the last word of its ExecStart.
      serverConfig = lib.last (lib.splitString " " config.systemd.services.grafana.serviceConfig.ExecStart);
    in [
      (pkgs.writeShellScript "grafana-reset-admin-password" ''
        exec ${lib.getExe grafana} cli --homepath ${grafana}/share/grafana --config ${serverConfig} \
          admin reset-admin-password --password-from-stdin < "$CREDENTIALS_DIRECTORY/admin-password"
      '')
    ];
  };

  # Grafana has no user provisioning, so this unit keeps the Viewer `harald` in
  # line with sops through the admin API after every Grafana start. The password
  # is only reset when it no longer logs in, because a reset ends his sessions.
  systemd.services.grafana-users = {
    description = "Grafana users from sops";
    after = ["grafana.service"];
    requires = ["grafana.service"];
    partOf = ["grafana.service"];
    wantedBy = ["grafana.service"];
    path = [pkgs.curl pkgs.jq];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      DynamicUser = true;
      LoadCredential = [
        "admin-password:/run/secrets/grafana-admin-password"
        "harald-password:/run/secrets/grafana-harald-password"
      ];
    };
    script = ''
      set -euo pipefail
      api=http://127.0.0.1:3000/api
      login=harald
      creds=$CREDENTIALS_DIRECTORY
      # Credentials reach curl as a config file on a pipe (printf is a builtin), never in argv.
      as() { printf 'header = "Authorization: Basic %s"\n' "$({ printf '%s:' "$1"; cat "$creds/$2"; } | base64 -w0)"; }
      admin() { curl -sSf -K <(as admin admin-password) -H 'Content-Type: application/json' "$@"; }
      password() { jq -n --rawfile p "$creds/harald-password" '{password: $p}'; }

      for _ in $(seq 60); do
        curl -sf "$api/health" > /dev/null && break
        sleep 1
      done

      if id=$(admin "$api/users/lookup?loginOrEmail=$login" | jq -e .id); then
        if ! curl -sf -K <(as "$login" harald-password) "$api/user" > /dev/null; then
          password | admin -X PUT --data-binary @- "$api/admin/users/$id/password" > /dev/null
        fi
      else
        id=$(password | jq --arg l "$login" '. + {login: $l, name: "Harald"}' \
          | admin -X POST --data-binary @- "$api/admin/users" | jq -e .id)
      fi
      admin -X PATCH -d '{"role": "Viewer"}' "$api/orgs/1/users/$id" > /dev/null
    '';
  };
}
