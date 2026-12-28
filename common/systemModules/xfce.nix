{pkgs, ...}: {
	environment = {
		systemPackages = with pkgs; [
			xfce4-docklike-plugin
		];
	};
	services = {
		libinput = {
			mouse = {
				accelProfile = "flat";
				middleEmulation = false;
			};
		};
		xserver = {
			enable = true;
			desktopManager = {
				xfce = {
					enable = true;
				};
			};
		};
		# reapply saved display profiles on hotplug/resume (`autorandr --save <name>` to create one)
		autorandr = {
			enable = true;
		};
		# xfce enables gnome-keyring, which clashes with programs.ssh.startAgent in crypt.nix
		gnome = {
			gcr-ssh-agent = {
				enable = false;
			};
		};
	};
}
