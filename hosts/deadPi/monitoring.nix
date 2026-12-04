# Ships deadPi's metrics and logs to deadMon:
# host metrics, the journal, restic rest-server and SMART data, pushed by Alloy
# to deadMon's auth proxy as user alloy.
{
  config,
  vars,
  ...
}: let
  deadmon = "http://${vars.deadMon.ip}:8080";
  restServer = config.services.restic.server.listenAddress;
  smartctl = config.services.prometheus.exporters.smartctl;
in {
  # Metrics on the rest-server's own port under /metrics, left without auth so
  # Alloy scrapes them with no credentials.
  services.restic.server = {
    prometheus = true;
    extraFlags = ["--prometheus-no-auth"];
  };

  # USB disks; with no devices listed it finds them itself.
  services.prometheus.exporters.smartctl = {
    enable = true;
    listenAddress = "127.0.0.1";
  };

  sops.secrets.push-password = {
    sopsFile = vars.sopsFiles.deadPi;
    restartUnits = ["alloy.service"];
  };

  environment.etc."alloy/config.alloy".text = ''
    local.file "push_password" {
      filename  = sys.env("CREDENTIALS_DIRECTORY") + "/push-password"
      is_secret = true
    }

    prometheus.exporter.unix "deadpi" { }

    discovery.relabel "deadpi" {
      targets = array.concat(
        prometheus.exporter.unix.deadpi.targets,
        [
          {"__address__" = "${restServer}", "job" = "restic"},
          {"__address__" = "127.0.0.1:${toString smartctl.port}", "job" = "smartctl"},
        ],
      )

      rule {
        target_label = "instance"
        replacement  = "deadpi"
      }
    }

    prometheus.scrape "deadpi" {
      targets    = discovery.relabel.deadpi.output
      forward_to = [prometheus.remote_write.deadmon.receiver]
    }

    prometheus.remote_write "deadmon" {
      endpoint {
        url = "${deadmon}/api/v1/write"

        basic_auth {
          username = "alloy"
          password = local.file.push_password.content
        }
      }
    }

    loki.relabel "journal" {
      forward_to = []

      rule {
        source_labels = ["__journal__systemd_unit"]
        target_label  = "unit"
      }

      rule {
        source_labels = ["__journal_priority_keyword"]
        target_label  = "level"
      }
    }

    loki.source.journal "deadpi" {
      relabel_rules = loki.relabel.journal.rules
      labels        = {"job" = "journal", "host" = "deadpi"}
      forward_to    = [loki.write.deadmon.receiver]
    }

    loki.write "deadmon" {
      endpoint {
        url = "${deadmon}/loki/api/v1/push"

        basic_auth {
          username = "alloy"
          password = local.file.push_password.content
        }
      }
    }
  '';

  services.alloy = {
    enable = true;
    extraFlags = [
      "--server.http.listen-addr=127.0.0.1:12345"
      "--disable-reporting"
    ];
  };
  systemd.services.alloy.serviceConfig.LoadCredential = ["push-password:${config.sops.secrets.push-password.path}"];
}
