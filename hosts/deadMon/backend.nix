{pkgs, ...}: let
  pushUser = "vmagent";
  pushPassword = "/run/secrets/push-password";
  vmCred = "/run/credentials/victoriametrics.service/basic_auth_password";
  grafanaCred = name: "$__file{/run/credentials/grafana.service/${name}}";

  local = port: [{targets = ["127.0.0.1:${toString port}"];}];
  withAuth = {
    username = pushUser;
    password_file = vmCred;
  };
  probe = module: targets: {
    job_name = "blackbox-${module}";
    metrics_path = "/probe";
    params.module = [module];
    static_configs = [{inherit targets;}];
    relabel_configs = [
      {
        source_labels = ["__address__"];
        target_label = "__param_target";
      }
      {
        source_labels = ["__param_target"];
        target_label = "instance";
      }
      {
        target_label = "__address__";
        replacement = "127.0.0.1:9115";
      }
    ];
  };
in {
  services.victoriametrics = {
    enable = true;
    listenAddress = ":8428";
    retentionPeriod = "13";
    basicAuthUsername = pushUser;
    basicAuthPasswordFile = pushPassword;
    checkConfig = false;
    prometheusConfig = {
      global.scrape_interval = "30s";
      scrape_configs = [
        {
          job_name = "node";
          static_configs = local 9100;
        }
        {
          job_name = "pve";
          metrics_path = "/pve";
          params.target = ["10.10.20.10"];
          static_configs = local 9221;
        }
        (probe "icmp" ["10.10.10.194"])
        (probe "http_2xx" ["https://10.10.10.194"])
        {
          job_name = "vector";
          static_configs = local 9598;
        }
        {
          job_name = "victoriametrics";
          static_configs = local 8428;
          basic_auth = withAuth;
        }
        {
          job_name = "victorialogs";
          static_configs = local 9428;
          basic_auth = withAuth;
        }
      ];
    };
  };

  services.victorialogs = {
    enable = true;
    listenAddress = ":9428";
    basicAuthUsername = pushUser;
    basicAuthPasswordFile = pushPassword;
    extraOptions = [
      "-retentionPeriod=30d"
      "-retention.maxDiskSpaceUsageBytes=40GiB"
    ];
  };

  services.vector = {
    enable = true;
    validateConfig = false;
    settings = {
      secret.creds = {
        type = "directory";
        path = "/run/credentials/vector.service";
      };
      sources = {
        talos = {
          type = "socket";
          mode = "tcp";
          address = "0.0.0.0:6050";
          decoding.codec = "json";
        };
        vector_metrics.type = "internal_metrics";
      };
      sinks = {
        victorialogs = {
          type = "http";
          inputs = ["talos"];
          uri = "http://127.0.0.1:9428/insert/jsonline?_stream_fields=talos-service&_msg_field=msg&_time_field=talos-time";
          encoding.codec = "json";
          framing.method = "newline_delimited";
          auth = {
            strategy = "basic";
            user = pushUser;
            password = "SECRET[creds.push-password]";
          };
        };
        prometheus = {
          type = "prometheus_exporter";
          inputs = ["vector_metrics"];
          address = "127.0.0.1:9598";
        };
      };
    };
  };
  systemd.services.vector.serviceConfig.LoadCredential = ["push-password:${pushPassword}"];

  services.grafana = {
    enable = true;
    declarativePlugins = with pkgs.grafanaPlugins; [
      prometheus
      victoriametrics-logs-datasource
    ];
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
          name = "VictoriaMetrics";
          uid = "victoriametrics";
          type = "prometheus";
          url = "http://127.0.0.1:8428";
          isDefault = true;
          basicAuth = true;
          basicAuthUser = pushUser;
          secureJsonData.basicAuthPassword = grafanaCred "push-password";
        }
        {
          name = "VictoriaLogs";
          uid = "victorialogs";
          type = "victoriametrics-logs-datasource";
          url = "http://127.0.0.1:9428";
          basicAuth = true;
          basicAuthUser = pushUser;
          secureJsonData.basicAuthPassword = grafanaCred "push-password";
        }
      ];
    };
  };
  systemd.services.grafana.serviceConfig.LoadCredential = [
    "admin-password:/run/secrets/grafana-admin-password"
    "secret-key:/run/secrets/grafana-secret-key"
    "push-password:${pushPassword}"
  ];

  services.prometheus.exporters = {
    node = {
      enable = true;
      listenAddress = "127.0.0.1";
    };
    pve = {
      enable = true;
      listenAddress = "127.0.0.1";
      environmentFile = "/run/secrets/pve-token";
    };
    blackbox = {
      enable = true;
      listenAddress = "127.0.0.1";
      configFile = pkgs.writeText "blackbox.yml" (builtins.toJSON {
        modules = {
          icmp.prober = "icmp";
          http_2xx = {
            prober = "http";
            http.tls_config.insecure_skip_verify = true;
          };
        };
      });
    };
  };
}
