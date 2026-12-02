{
  pkgs,
  lib,
  ...
}: let
  pushUser = "alloy";
  nasApi = "https://10.10.10.194:446/graphql";
  scrutinyApi = "http://10.10.10.194:8081/api/summary";
  grafanaCred = name: "$__file{/run/credentials/grafana.service/${name}}";

  # One query for everything the dashboards and alerts read from Unraid.
  unraidQuery = builtins.toJSON {
    query = "{ array { state capacity { kilobytes { free used total } } disks { name device status temp size fsSize fsFree fsUsed numErrors type isSpinning } parities { name device status temp size numErrors isSpinning } caches { name device status temp size fsSize fsFree fsUsed numErrors } parityCheckStatus { status progress errors running } } docker { containers { names state autoStart } } }";
  };
  diskStatus = {
    DISK_OK = 1;
    DISK_NP = 0;
    DISK_NP_DSBL = 0;
    DISK_NP_MISSING = 0;
    DISK_INVALID = 0;
    DISK_WRONG = 0;
    DISK_DSBL = 0;
    DISK_DSBL_NEW = 0;
    DISK_NEW = 0;
  };
  disks = role: path: {
    name = "unraid_disk";
    type = "object";
    inherit path;
    labels = {
      inherit role;
      disk = "{.name}";
      device = "{.device}";
    };
    values = {
      ok = "{.status}";
      temp_celsius = "{.temp}";
      errors = "{.numErrors}";
      size_kilobytes = "{.size}";
      fs_size_kilobytes = "{.fsSize}";
      fs_free_kilobytes = "{.fsFree}";
    };
    valueconverter."{.status}" = diskStatus;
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
        metrics = [
          {
            name = "unraid_array";
            type = "object";
            path = "{.data.array}";
            labels = {};
            values.started = "{.state}";
            valueconverter."{.state}" = {
              STARTED = 1;
              STOPPED = 0;
            };
          }
          {
            name = "unraid_array_kilobytes";
            type = "object";
            path = "{.data.array.capacity.kilobytes}";
            labels = {};
            values = {
              free = "{.free}";
              used = "{.used}";
              total = "{.total}";
            };
          }
          (disks "data" "{.data.array.disks[*]}")
          (disks "parity" "{.data.array.parities[*]}")
          (disks "cache" "{.data.array.caches[*]}")
          {
            name = "unraid_parity_check";
            type = "object";
            path = "{.data.array.parityCheckStatus}";
            labels.status = "{.status}";
            values.progress_percent = "{.progress}";
          }
          {
            name = "unraid_container";
            type = "object";
            path = "{.data.docker.containers[*]}";
            labels = {
              container = "{.names[0]}";
              autostart = "{.autoStart}";
            };
            values.running = "{.state}";
            valueconverter."{.state}" = {
              RUNNING = 1;
              EXITED = 0;
              CREATED = 0;
              PAUSED = 0;
              RESTARTING = 0;
              DEAD = 0;
            };
          }
        ];
      };
      scrutiny.metrics = [
        {
          name = "scrutiny_device";
          type = "object";
          path = "{.data.summary[*]}";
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
    // deadMon itself, the NAS probes and the NAS APIs, all into Prometheus.
    prometheus.exporter.unix "deadmon" { }

    prometheus.exporter.self "alloy" { }

    prometheus.exporter.blackbox "nas" {
      config = "{ modules: { icmp: { prober: icmp }, https: { prober: http, http: { tls_config: { insecure_skip_verify: true } } } } }"
      target {
        name    = "nas-ping"
        address = "10.10.10.194"
        module  = "icmp"
      }
      target {
        name    = "nas-https"
        address = "https://10.10.10.194:446"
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

    prometheus.scrape "blackbox" {
      targets    = prometheus.exporter.blackbox.nas.targets
      job_name   = "blackbox"
      forward_to = [prometheus.remote_write.local.receiver]
    }

    prometheus.scrape "nas_api" {
      targets = [
        {"__address__" = "127.0.0.1:7979", "__param_module" = "unraid", "__param_target" = "${nasApi}", "job" = "unraid", "instance" = "tower"},
        {"__address__" = "127.0.0.1:7979", "__param_module" = "scrutiny", "__param_target" = "${scrutinyApi}", "job" = "scrutiny", "instance" = "tower"},
      ]
      metrics_path    = "/probe"
      scrape_interval = "60s"
      scrape_timeout  = "30s"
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
      stage.label_drop {
        values = ["exporter"]
      }
      stage.static_labels {
        values = { job = "talos", host = "talos-lab" }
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
  # The only way in for pushes: basic auth with the shared push password, then
  # Prometheus (remote write, OTLP) or Loki (push API, OTLP logs) on localhost.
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

  # nginx wants an htpasswd file; it is derived from the push password at boot.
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
      };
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
  # ICMP probes to the NAS.
  systemd.services.alloy.serviceConfig.AmbientCapabilities = ["CAP_NET_RAW"];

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

  services.grafana = {
    enable = true;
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
  systemd.services.grafana.serviceConfig.LoadCredential = [
    "admin-password:/run/secrets/grafana-admin-password"
    "secret-key:/run/secrets/grafana-secret-key"
  ];
}
