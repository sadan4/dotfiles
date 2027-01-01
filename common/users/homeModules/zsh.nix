{pkgs, ...}: let
	# https://github.com/romkatv/powerlevel10k#how-do-i-configure-instant-prompt
	instantPrompt =
		pkgs.lib.mkOrder 500
		# sh
		''
			# Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.zshrc.
			# Initialization code that may require console input (password prompts, [y/n]
			# confirmations, etc.) must go above this block; everything else may go below.
			if [[ -r "''${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-''${(%):-%n}.zsh" ]]; then
			  source "''${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-''${(%):-%n}.zsh"
			fi
		'';
	zshMainInit =
		# sh
		''
			source ${pkgs.zsh-powerlevel10k}/share/zsh-powerlevel10k/powerlevel10k.zsh-theme
			[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh
			source ${pkgs.zsh-syntax-highlighting}/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
			setopt globstarshort
			source ${
				pkgs.runCommand "docker-compgen" {} ''
					${pkgs.docker}/bin/docker completion zsh > $out
				''
			}
			# *c*d into *n*ew *d*irectory
			cnd() {
			    mkdir $1 && cd $1;
			}
			# MUST COME AFTER p10k
			# make  clear the scrollback buffer as well as the screen
			# copy clear-screen into _orig_clear_Screen
			zle -A clear-screen _orig_clear_screen
			# define zsh widget func
			_CLEAR() {
			    # clears the scrollback buffer
			    printf '\033[3J'
			    # call the orig clear-screen to do some housekeeping
			    zle _orig_clear_screen
			}
			# define our new widget
			zle -N _CLEAR _CLEAR
			# bind it to
			bindkey  _CLEAR
		'';
	initContent = pkgs.lib.mkMerge [instantPrompt zshMainInit];
in {
	home = {
		packages = with pkgs; [
			powershell
			zsh-powerlevel10k
			zsh-syntax-highlighting
			asciinema
			asciinema-agg
			fd
			eza
			sl
		];
		sessionVariables = {
			POWERSHELL_PATH = "${pkgs.powershell}/bin/pwsh";
		};
		shellAliases = {
			"ls" = "eza";
		};
		file = {
			p10k = {
				recursive = true;
				source = ../../../dotfiles/p10k.zsh;
				target = ".p10k.zsh";
			};
		};
	};
	programs = {
		direnv = {
			enable = true;
			enableZshIntegration = true;
			nix-direnv = {
				enable = true;
			};
			# https://github.com/isabelroses/dotfiles/blob/27a3defc65a789f9c01e663f73e93de247454fc8/home/isabel/discord.nix
			# store direnv in cache and not per project
			# <https://github.com/direnv/direnv/wiki/Customizing-cache-location#hashed-directories>
			stdlib = ''
				: ''${XDG_CACHE_HOME:=$HOME/.cache}
				declare -A direnv_layout_dirs

				direnv_layout_dir() {
				  echo "''${direnv_layout_dirs[$PWD]:=$(
				    echo -n "$XDG_CACHE_HOME"/direnv/layouts/
				    echo -n "$PWD" | sha1sum | cut -d ' ' -f 1
				  )}"
				}
			'';
		};
		zoxide = {
			enable = true;
			enableZshIntegration = true;
		};
		zsh = {
			enable = true;
			oh-my-zsh.enable = true;
			inherit initContent;
			enableCompletion = true;
			history = {
				size = 1000000;
				save = 1000000;
			};
			plugins = [
				{
					name = "zsh-nix-shell";
					file = "nix-shell.plugin.zsh";
					src =
						pkgs.fetchFromGitHub {
							owner = "chisui";
							repo = "zsh-nix-shell";
							rev = "v0.8.0";
							sha256 = "1lzrn0n4fxfcgg65v0qhnj7wnybybqzs4adz7xsrkgmcsr0ii8b7";
						};
				}
			];
		};
	};
}
