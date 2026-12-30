{
	description = "Nixos config flake";

	inputs = {
		saladware = {
			url = "github:sadan4/sadan.zip";
			inputs.nixpkgs.follows = "nixpkgs-unstable";
		};
		tf2-rpc = {
			url = "git+https://codeberg.org/paige/tf2-rpc";
			inputs.nixpkgs.follows = "nixpkgs";
		};
		nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";
		nixpkgs.url = "github:nixos/nixpkgs/nixos-26.05";
		sops-nix = {
			url = "github:Mic92/sops-nix";
		};
		nix-index-database = {
			url = "github:nix-community/nix-index-database";
			inputs.nixpkgs.follows = "nixpkgs";
		};
		nixos-wsl = {
			url = "github:nix-community/nixos-wsl";
			inputs.nixpkgs.follows = "nixpkgs";
		};
		stylix = {
			url = "github:danth/stylix/release-26.05";
			inputs.nixpkgs.follows = "nixpkgs";
		};
		stylix-unstable = {
			url = "github:danth/stylix";
			inputs.nixpkgs.follows = "nixpkgs-unstable";
		};
		home-manager = {
			url = "github:nix-community/home-manager/release-26.05";
			inputs.nixpkgs.follows = "nixpkgs";
		};
		home-manager-unstable = {
			url = "github:nix-community/home-manager";
			inputs.nixpkgs.follows = "nixpkgs-unstable";
		};
		plasma-manager = {
			url = "github:nix-community/plasma-manager";
			# inputs.nixpkgs.follows = "nixpkgs-unstable";
			# inputs.home-manager.follows = "home-manager-unstable";
			inputs = {
				nixpkgs.follows = "nixpkgs";
				home-manager.follows = "home-manager";
			};
		};
		chrome-pak = {
			url = "github:sadan4/chrome-pak-customizer";
		};
		ceserver = {
			url = "github:sadan4/ceserver";
			inputs.nixpkgs.follows = "nixpkgs";
		};
		caelestia-shell = {
			url = "github:sadan4/shell";
			inputs.nixpkgs.follows = "nixpkgs-unstable";
		};
		glymur.url = "github:burk3/glymur-flake/7d111a17c369d54206348209ea04251dc5f41874";
		flake-parts.url = "github:hercules-ci/flake-parts";
		nix-cppman = {
			url = "github:sadan4/cppman";
			inputs.nixpkgs.follows = "nixpkgs";
		};
		transcode = {
			url = "github:sadan4/transcode";
			inputs.nixpkgs.follows = "nixpkgs-unstable";
		};
	};
	outputs = {
		self,
		nixos-wsl,
		nixpkgs,
		nixpkgs-unstable,
		flake-parts,
		...
	} @ inputs: let
		a16Args = {
			inherit inputs;
			stable =
				import nixpkgs {
					system = "aarch64-linux";
					config.allowUnfree = true;
				};
			unstable =
				import nixpkgs-unstable {
					system = "aarch64-linux";
					config.allowUnfree = true;
				};
		};
	in
		flake-parts.lib.mkFlake {inherit inputs;} {
			debug = true;
			systems = ["x86_64-linux"];
			perSystem = {
				config,
				pkgs,
				...
			}: {
				formatter = pkgs.alejandra;
			};
			flake = {
				homeConfigurations = {
					nixd =
						inputs.home-manager-unstable.lib.homeManagerConfiguration {
							pkgs = nixpkgs-unstable.legacyPackages.x86_64-linux;
							modules = [
								{
									home = {
										stateVersion = "24.05";
										username = "nixd";
										homeDirectory = "/dev/null";
									};
								}
								(
									{pkgs, ...}: {
										wayland.windowManager.hyprland.enable = true;
										home = {
											packages = with pkgs; [nixd];
										};
									}
								)
							];
						};
				};
				nixosConfigurations = {
					nixd = nixpkgs-unstable.lib.nixosSystem {};
					serverpc =
						nixpkgs-unstable.lib.nixosSystem rec {
							system = "x86_64-linux";
							specialArgs = {
								isWsl = false;
								inherit inputs;
								stable =
									import nixpkgs {
										inherit system;
										config = {
											allowUnfree = true;
										};
									};
							};
							modules = [
								(
									{pkgs, ...}: {
										_module.args = {
											unstable = pkgs;
										};
									}
								)
								./boxes/serverpc/configuration.nix
								inputs.home-manager-unstable.nixosModules.default
								inputs.stylix-unstable.nixosModules.stylix
							];
						};
					desktopIso =
						nixpkgs.lib.nixosSystem {
							system = "aarch64-linux";
							modules = [
								(
									{
										pkgs,
										modulesPath,
										lib,
										...
									}: {
										imports = [(modulesPath + "/installer/cd-dvd/installation-cd-graphical-calamares-gnome.nix")];
										boot.kernelPackages = pkgs.linuxPackages_testing;
										boot.supportedFilesystems =
											lib.mkForce [
												"btrfs"
												"reiserfs"
												"vfat"
												"f2fs"
												"xfs"
												"ntfs"
												"cifs"
												"ext4"
											];
									}
								)
							];
						};
					# ASUS Zenbook A16.
					a16 =
						nixpkgs.lib.nixosSystem {
							specialArgs = a16Args;
							modules = [
								./boxes/a16/configuration.nix
								inputs.home-manager.nixosModules.default
								inputs.stylix.nixosModules.stylix
							];
						};
					nix-desktop-evo4b5 =
						nixpkgs-unstable.lib.nixosSystem rec {
							specialArgs = {
								isWsl = false;
								inherit inputs;
								stable =
									import nixpkgs {
										inherit system;
										config = {
											allowUnfree = true;
										};
									};
							};
							system = "x86_64-linux";
							modules = [
								(
									{pkgs, ...}: {
										_module.args = {
											unstable = pkgs;
										};
									}
								)
								./boxes/desktop/configuration.nix
								inputs.home-manager-unstable.nixosModules.default
								inputs.stylix-unstable.nixosModules.stylix
								inputs.nix-index-database.nixosModules.nix-index
								{programs.nix-index-database.comma.enable = true;}
							];
						};
					arm-laptop-evo4b5 =
						nixpkgs.lib.nixosSystem rec {
							system = "aarch64-linux";
							specialArgs = {
								isWsl = true;
								inputs =
									inputs
									// {
										inherit nixpkgs;
										home-manager-unstable = inputs.home-manager-unstable;
									};
								unstable =
									import nixpkgs-unstable {
										inherit system;
										config = {
											allowUnfree = true;
										};
									};
							};
							modules = [
								(
									{pkgs, ...}: {
										_module.args = {
											stable = pkgs;
										};
									}
								)
								./boxes/wsl/configuration.nix
								inputs.home-manager.nixosModules.default
								inputs.stylix.nixosModules.stylix
								nixos-wsl.nixosModules.default
							];
						};
					wsl-desktop-evo4b5 =
						nixpkgs.lib.nixosSystem rec {
							system = "x86_64-linux";
							specialArgs = {
								inherit inputs;
								isWsl = true;
								unstable =
									import nixpkgs-unstable {
										inherit system;
										config = {
											allowUnfree = true;
										};
									};
							};
							modules = [
								(
									{pkgs, ...}: {
										_module.args = {
											stable = pkgs;
										};
									}
								)
								nixos-wsl.nixosModules.default
								./boxes/wsl-desktop-evo4b5/configuration.nix
								inputs.home-manager.nixosModules.default
								inputs.nix-index-database.nixosModules.nix-index
								{programs.nix-index-database.comma.enable = true;}
							];
						};
					# nixosConfigurations.default = nixpkgs.lib.nixosSystem {
					#   specialArgs = {inherit inputs;};
					#   modules = [
					#     ./boxes/desktop/configuration.nix
					#     inputs.home-manager.nixosModules.default
					#   ];
					# };
					# cpkg = forAllSystems(system: import ./customPackages);
				};
			};
		};
}
