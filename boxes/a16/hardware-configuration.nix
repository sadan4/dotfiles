{
	config,
	inputs,
	lib,
	pkgs,
	...
}: let
	audio = config.hardware.asus-zenbook-a16.audio;
	ucm =
		pkgs.callPackage "${inputs.glymur}/modules/audio/ucm.nix" {
			inherit (audio) longName compressor;
			levels = {
				inherit (audio.levels) wooferDigital tweeterDigital ampVolume;
			};
			alsa-ucm-conf =
				pkgs.runCommand "alsa-ucm-conf-glymur-dir" {inherit (pkgs.alsa-ucm-conf) version;} ''
          					cp -r --no-preserve=mode ${pkgs.alsa-ucm-conf} $out
          					mkdir -p $out/share/alsa/ucm2/Qualcomm/glymur
          				'';
		};
	ucm2 = lib.mkForce "${ucm}/share/alsa/ucm2";
in {
	imports = [
		inputs.glymur.nixosModules.default
	];
	# FIXME: re-enable once on 26.11
	disabledModules = ["${inputs.glymur}/modules/inference.nix"];

	hardware = {
		asus-zenbook-a16 = {
			kernel = {
				pkgs = import inputs.glymur.inputs.nixpkgs {system = "aarch64-linux";};
			};
		};
		# our device tree
		deviceTree = {
			filter = "*glymur-asus-zenbook-a16-ux3607oa.dtb";
		};
	};

	environment = {
		variables = {
			ALSA_CONFIG_UCM2 = ucm2;
		};
	};
	systemd = {
		user = {
			services = let
				environment = {
					ALSA_CONFIG_UCM2 = ucm2;
				};
			in {
				pipewire = {
					inherit environment;
				};
				wireplumber = {
					inherit environment;
				};
			};
		};
	};

	boot = {
		loader = {
			systemd-boot = {
				enable = true;
				configurationLimit = 10;
			};
			efi = {
				canTouchEfiVariables = false;
			};
			timeout = 3;
		};
	};

	fileSystems = {
		"/" = {
			device = "/dev/disk/by-partlabel/a16-root";
			fsType = "ext4";
		};
		"/boot" = {
			device = "/dev/disk/by-partlabel/a16-boot";
			fsType = "vfat";
			options = ["umask=0077"];
		};
	};
	zramSwap = {
		enable = true;
	};

	nixpkgs = {
		hostPlatform = lib.mkDefault "aarch64-linux";
	};
}
