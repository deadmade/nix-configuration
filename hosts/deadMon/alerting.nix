{
  pkgs,
  lib,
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
      homeserver-url = "https://matrix.deadmade.de";
      user-id = "@alerts:deadmade.de";
      access-token = "\${MATRIX_TOKEN}";
      room-mapping.homelab-alerts = "\${MATRIX_ROOM_ID}";
    };
    templating = {
      firing-template = "<p><strong>{{ .Alert.Status | ToUpper }}</strong> {{ .Alert.Labels.alertname }}: {{ .Alert.Annotations.summary }}</p>";
      resolved-template = "<p><strong>RESOLVED</strong> {{ .Alert.Labels.alertname }}: {{ .Alert.Annotations.summary }}</p>";
    };
  });
in {
  services.vmalert.instances.default = {
    enable = true;
    settings = {
      rule = ["${./rules.yaml}"];
      "datasource.url" = "http://127.0.0.1:8428";
      "datasource.basicAuth.username" = "vmagent";
      "datasource.basicAuth.passwordFile" = "/run/credentials/vmalert-default.service/push-password";
      "notifier.url" = ["http://127.0.0.1:9093"];
      "httpListenAddr" = "127.0.0.1:8880";
    };
  };
  systemd.services.vmalert-default.serviceConfig.LoadCredential = ["push-password:/run/secrets/push-password"];

  services.prometheus.alertmanager = {
    enable = true;
    listenAddress = "127.0.0.1";
    configuration = {
      route = {
        receiver = "matrix";
        group_by = ["alertname"];
        routes = [
          {
            matchers = [''alertname="Watchdog"''];
            receiver = "healthchecks-url";
            group_wait = "0s";
            repeat_interval = "5m";
          }
          {
            matchers = [''alertname="ClusterAlive"''];
            receiver = "healthchecks-cluster-url";
            group_wait = "0s";
            repeat_interval = "5m";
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
      options.path = ./dashboards;
    }
  ];
}
