{
  pkgs,
  lib,
  vars,
  ...
}: let
  receiverPort = 9088;
  amCred = name: "/run/credentials/alertmanager.service/${name}";
  heartbeat = name: {
    inherit name;
    webhook_configs = [
      {
        url_file = amCred name;
        send_resolved = false;
      }
    ];
  };
  receiverConfig = pkgs.writeText "matrix-alertmanager-receiver.yaml" (builtins.toJSON {
    http = {
      address = "127.0.0.1";
      port = receiverPort;
      alerts-path-prefix = "/alerts";
    };
    matrix = {
      homeserver-url = vars.homelab.matrix.homeserverUrl;
      user-id = vars.homelab.matrix.userId;
      access-token = "\${MATRIX_TOKEN}";
      room-mapping.homelab-alerts = "\${MATRIX_ROOM_ID}";
    };
    templating = {
      firing-template = "<p><strong>{{ .Alert.Status | ToUpper }}</strong> {{ .Alert.Labels.alertname }}: {{ .Alert.Annotations.summary }}</p>";
      resolved-template = "<p><strong>RESOLVED</strong> {{ .Alert.Labels.alertname }}: {{ .Alert.Annotations.summary }}</p>";
    };
  });
in {
  services.prometheus = {
    ruleFiles = [vars.deadMon.ruleFile];
    alertmanagers = [{static_configs = [{targets = ["127.0.0.1:9093"];}];}];
  };

  services.prometheus.alertmanager = {
    enable = true;
    listenAddress = "127.0.0.1";
    configuration = {
      route = {
        receiver = "matrix";
        group_by = ["alertname"];
        # repeat_interval is checked on the 5m group_interval tick and 5m misses it by milliseconds, so 4m beats every 5m.
        routes = [
          {
            matchers = [''alertname="Watchdog"''];
            receiver = "healthchecks-url";
            group_wait = "0s";
            repeat_interval = "4m";
          }
          {
            matchers = [''alertname="ClusterAlive"''];
            receiver = "healthchecks-cluster-url";
            group_wait = "0s";
            repeat_interval = "4m";
          }
        ];
      };
      receivers = [
        {
          name = "matrix";
          webhook_configs = [{url = "http://127.0.0.1:${toString receiverPort}/alerts/homelab-alerts";}];
        }
        (heartbeat "healthchecks-url")
        (heartbeat "healthchecks-cluster-url")
      ];
    };
  };
  systemd.services.alertmanager.serviceConfig.LoadCredential = [
    "healthchecks-url:/run/secrets/healthchecks-url"
    "healthchecks-cluster-url:/run/secrets/healthchecks-cluster-url"
  ];

  systemd.services.matrix-alertmanager-receiver = {
    description = "Forwards Alertmanager notifications to Matrix";
    wantedBy = ["multi-user.target"];
    after = ["network-online.target"];
    wants = ["network-online.target"];
    startLimitIntervalSec = 0;
    script = ''
      MATRIX_TOKEN="$(< "$CREDENTIALS_DIRECTORY/matrix-token")"
      MATRIX_ROOM_ID="$(< "$CREDENTIALS_DIRECTORY/matrix-room-id")"
      export MATRIX_TOKEN MATRIX_ROOM_ID
      exec ${lib.getExe pkgs.matrix-alertmanager-receiver} --config-path ${receiverConfig}
    '';
    serviceConfig = {
      DynamicUser = true;
      Restart = "always";
      RestartSec = "30s";
      LoadCredential = [
        "matrix-token:/run/secrets/matrix-token"
        "matrix-room-id:/run/secrets/matrix-room-id"
      ];
    };
  };

  services.grafana.provision.dashboards.settings.providers = [
    {
      name = "homelab";
      options.path = vars.deadMon.dashboardsDir;
    }
  ];
}
