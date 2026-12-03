{pkgs, ...}: {
	imports = [
		../pinned.nix
		../lazygit.nix
	];
	home = {
		packages = with pkgs; [
			git
			act
			gh
		];
		file = {
			ghcli = {
				source = ../../../../dotfiles/gh/config.yml;
				target = "./.config/gh/config.yml";
			};
		};
	};
	programs = {
		git = {
			enable = true;
			lfs = {
				enable = true;
			};
			settings = {
				user = {
					name = "sadan";
					email = "117494111+sadan4@users.noreply.github.com";
				};
				gpg = {
					format = "ssh";
				};
				user = {
					signingkey = "~/.ssh/id_mldsa44_ed25519";
				};
				commit = {
					# yes, commit is `gpgsign` and tag is `gpgSign`
					gpgsign = true;
				};
				tag = {
					# yes, commit is `gpgsign` and tag is `gpgSign`
					gpgSign = true;
				};
				core = {
					autocrlf = "input";
				};
				pull = {
					rebase = true;
				};
				push = {
					autoSetupRemote = true;
				};
				init = {
					defaultBranch = "main";
				};
				rerere = {
					enabled = true;
				};
			};
		};
	};
}
