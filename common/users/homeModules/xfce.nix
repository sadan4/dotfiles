{
	config,
	lib,
	pkgs,
	...
}: let
	xfconf-query = "${pkgs.xfconf}/bin/xfconf-query";
in {
	imports = [
		# TODO: import dynamically based on hostname
		./displays/nix-desktop-evo4b5.xfce.nix
	];
	# Flat mouse acceleration lives in systemModules/xfce.nix (services.libinput), xfce only supports it per-device
	xfconf = {
		settings = {
			# Panels themselves are defined per display, see displays/_makeXfcePanels.nix
			xfce4-panel = {
				# without this the panel runs its config migration on startup
				"configver" = 2;
				"panels/dark-mode" = true;
			};
			# xfsettingsd pushes these over XSETTINGS, which gtk prefers over the settings.ini stylix writes
			xsettings = {
				"Net/ThemeName" = config.gtk.theme.name;
				# match xfwm4's button_layout for apps drawing their own titlebar
				"Gtk/DecorationLayout" = ":minimize,maximize,close";
			};
			xfwm4 = {
				# xfwm4 has no keep-above button, so the left side is empty
				# O=menu, H=minimize, M=maximize, C=close, |=title
				"general/button_layout" = "|HMC";
			};
			# Dont open apps from last session (can lead to tons of random things bloating startup times)
			xfce4-session = {
				"general/SaveOnExit" = false;
				"general/AutoSave" = false;
			};
			xfce4-keyboard-shortcuts = {
				# xfwm4 tiles up on <Super>KP_Up, so plain <Super>Up is free
				"xfwm4/custom/<Super>Up" = "maximize_window_key";
				# null removes the property
				"xfwm4/custom/<Alt>F10" = null;
				# No busy cursor for commands launched from hotkeys
				"commands/custom/<Super>r/startup-notify" = false;
			};
		};
	};
	home = {
		activation = {
			# like plasma's overrideConfig: wipe the panel channel so panels/plugins removed from nix dont linger
			xfcePanelReset = lib.hm.dag.entryBefore ["xfconfSettings"] ''
				if [[ -v DBUS_SESSION_BUS_ADDRESS ]]; then
					run ${xfconf-query} -c xfce4-panel -p / -r -R || true
				else
					run ${pkgs.dbus}/bin/dbus-run-session --dbus-daemon=${pkgs.dbus}/bin/dbus-daemon \
						${xfconf-query} -c xfce4-panel -p / -r -R || true
				fi
			'';
			# the panel only reads its layout on startup
			xfcePanelRestart = lib.hm.dag.entryAfter ["xfconfSettings"] ''
				if [[ -v DBUS_SESSION_BUS_ADDRESS ]] && ${pkgs.procps}/bin/pgrep -u "$(id -u)" -x xfce4-panel > /dev/null; then
					run ${pkgs.xfce4-panel}/bin/xfce4-panel -r || true
				fi
			'';
		};
	};
	stylix = {
		targets = {
			# off by default upstream; sets gtk and xfwm4 title fonts through xfconf
			xfce = {
				enable = true;
			};
		};
	};
}
