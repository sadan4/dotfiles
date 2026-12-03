{NAME}: {
	lib,
	pkgs,
	...
}: let
	script = "/home/${NAME}/src/OSX-KVM/boot-single-gpu.sh";
	launcher = pkgs.writeShellScript "macos-session" (builtins.readFile ./mac-kvm-session.sh);
	desktopEntry =
		lib.generators.toINI {} {
			"Desktop Entry" = {
				Name = "macOS";
				Comment = "macOS VM with single-GPU passthrough";
				Exec = "${launcher} ${script}";
				Type = "Application";
			};
		};
	session =
		(pkgs.writeTextDir "share/wayland-sessions/macos.desktop" desktopEntry).overrideAttrs {
			passthru.providedSessions = ["macos"];
		};
in {
	services.displayManager.sessionPackages = [session];
	security.sudo.extraRules = [
		{
			users = [NAME];
			commands = [
				{
					command = script;
					options = ["NOPASSWD"];
				}
			];
		}
	];
}
