{
	config,
	pkgs,
	unstable,
	...
}: {
	imports = [
		./hardware-configuration.nix
		../../common/systemModules/audio.nix
		../../common/systemModules/hyprland.nix
		../../common/systemModules/ly.nix
		../../common/systemModules/tailscale.nix
		../../common/systemModules/crypt.nix
		../../common/systemModules/printing.nix
		../../common/systemModules/stylix.nix
		../../common/systemModules/nix.nix
		# USERS
		../../common/users/meyer-laptop
	];
	hardware = {
		bluetooth = {
			enable = true;
		};
	};
	networking = {
		hostName = "a16";
	};
	environment = {
		systemPackages = with pkgs; [
			nano
			curl
			wget
			ripgrep
			libnotify
			file
		];
		sessionVariables = {
			HOSTNAME = config.networking.hostName;
		};
	};
	time = {
		timeZone = "America/New_York";
	};

	nixpkgs = {
		config = {
			# ASUS/qualcomm firmware
			allowUnfree = true;
		};
	};

	# FIXME: re-enable
	stylix.overlays.enable = false;

	services = {
		upower = {
			enable = true;
		};
		power-profiles-daemon = {
			enable = true;
		};
	};

	programs = {
		hyprland = {
			package = unstable.hyprland;
			portalPackage = unstable.xdg-desktop-portal-hyprland;
		};
		zsh = {
			enable = true;
		};
		ssh = {
			enableAskPassword = true;
		};
	};

	system = {
		stateVersion = "26.05";
	};
}
