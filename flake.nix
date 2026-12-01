{
	description = "Language Server Protocol server for SWI-Prolog (lsp_server)";

	inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

	outputs = { self, nixpkgs }:
		let systems = [
				"x86_64-linux"
				"aarch64-linux"
				"x86_64-darwin"
				"aarch64-darwin"
			];
			forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
		in {
			packages = forAllSystems (pkgs: rec {
				lsp-server = pkgs.stdenvNoCC.mkDerivation {
					pname = "lsp_server";
					version = "3.17.0-unstable-2026-08-27";

					src = pkgs.fetchFromGitHub {
						owner = "jamesnvc";
						repo = "lsp_server";
						rev = "3a39f20a0b4c79d99093412b336e0d90f309f78a";
						hash = "sha256-EPshrgvlm/SJB/K3LYg4wNtsKNMuR6/hQDwIQoGIZ/c=";
					};

					nativeBuildInputs = [ pkgs.makeBinaryWrapper ];
					dontConfigure = true;
					dontBuild = true;

					installPhase = ''
						runHook preInstall
						mkdir -p "$out/bin"
						cp -r pack.pl prolog app LICENSE "$out/"

						# -p library=... puts the pack's prolog/ dir on SWI-Prolog's
						# library search path, so library(lsp_server) resolves.
						makeWrapper ${pkgs.swi-prolog}/bin/swipl "$out/bin/prolog-lsp" \
							--set-default LANG C.UTF-8 \
							--add-flags "-O -q -p library=$out/prolog -g use_module(library(lsp_server)) -g lsp_server:main -t halt --"

						# Stand-alone formatter shipped in the pack's app/ directory.
						makeWrapper ${pkgs.swi-prolog}/bin/swipl "$out/bin/prolog-formatter" \
							--set-default LANG C.UTF-8 \
							--add-flags "-O $out/app/formatter.pl"
						runHook postInstall
					'';

					doInstallCheck = true;
					installCheckPhase = ''
						runHook preInstallCheck
						export HOME=$TMPDIR
						${pkgs.swi-prolog}/bin/swipl -q -p library=$out/prolog \
							-g "use_module(library(lsp_server)), halt"
						runHook postInstallCheck
					'';

					meta = {
						description = "Language Server Protocol server for SWI-Prolog";
						homepage = "https://github.com/jamesnvc/lsp_server";
						license = pkgs.lib.licenses.bsd2;
						mainProgram = "prolog-lsp";
						platforms = pkgs.lib.platforms.unix;
					};
				};
				default = lsp-server;
			}
		);
	};
}
