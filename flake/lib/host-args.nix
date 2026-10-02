{
  inputs,
  vars,
  systems,
  projectOutputs,
}: hostConfig: let
  baseInputs = ["self" "nixpkgs" "nixpkgs-unstable" "home-manager"];
  hostInputs = inputs.nixpkgs.lib.getAttrs (baseInputs ++ (hostConfig.inputs or [])) inputs;
in {
  inherit vars systems;
  inputs = hostInputs;
  outputs = projectOutputs // {overlays = import ../../overlays {inputs = hostInputs;};};
}
