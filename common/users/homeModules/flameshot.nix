{
	config,
	lib,
	options,
	pkgs,
	...
}: {
	imports = [./pinned.nix];
	config = lib.mkMerge [
		{
			home = {
				packages = with pkgs.pinned; [
					flameshot
				];
			};
			# needed to workaround https://github.com/nix-community/home-manager/issues/2064
			systemd.user.targets.tray = {
				Unit = {
					Description = "Home Manager System Tray";
					Requires = ["graphical-session-pre.target"];
				};
			};
			xfconf = {
				settings = {
					xfce4-keyboard-shortcuts = {
						"commands/custom/Print" = "${pkgs.pinned.flameshot}/bin/flameshot gui";
						"commands/custom/Print/startup-notify" = false;
					};
				};
			};
			services = {
				flameshot = {
					enable = true;
					package = pkgs.pinned.flameshot;
					settings = {
						General = {
							savePath = "/home/${config.home.username}/ss/";
							saveAsFileExtension = ".png";
							showDesktopNotification = false;
						};
					};
				};
			};
		}
		# only when plasma-manager is imported
		(lib.optionalAttrs (options.programs ? plasma) {
			programs = {
				plasma = {
					hotkeys = {
						commands = {
							"flameshot" = {
								name = "flameshot";
								key = "Print";
								command = "flameshot gui";
							};
						};
					};
				};
			};
		})
	];
}
