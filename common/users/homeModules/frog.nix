{
	pkgs,
	inputs,
	...
}: {
	imports = [
		../../../customPackages
	];
	home = {
		packages = with pkgs.cpkg; [
			frog
		];
	};
	xfconf = {
		settings = {
			xfce4-keyboard-shortcuts = {
				"commands/custom/<Shift><Super>t" = "frog -e";
				"commands/custom/<Shift><Super>t/startup-notify" = false;
			};
		};
	};
	programs = {
#   	plasma = {
#   		hotkeys = {
#   			commands = {
#   				"ocr" = {
#   					name = "OCR";
#   					key = "Meta+Shift+T";
#   					command = "frog -e";
#   				};
#   			};
#   		};
#   	};
	};
}
