{lib, ...}: let
	makePanels = import ./_makeXfcePanels.nix;
	wallpaper = "${../../../../dotfiles/wallpaper.jpg}";
	# xrandr connector names, see `xrandr --listmonitors`
	outputs = [
		"DisplayPort-0"
		"DisplayPort-1"
		"HDMI-A-0"
	];
	panels = lib.imap0 (index: output:
		makePanels {
			inherit index output;
			# primary monitor
			tray = output == "DisplayPort-1";
		})
	outputs;
in {
	xdg = {
		configFile = lib.mergeAttrsList (map (p: p.configFiles) panels);
	};
	xfconf = {
		settings = {
			xfce4-panel =
				{
					"panels" = lib.concatMap (p: p.panelIds) panels;
				}
				// lib.mergeAttrsList (map (p: p.settings) panels);
			# xfdesktop keys backdrops per connector; with single-workspace-mode (the default) only workspace0 is read
			xfce4-desktop = lib.mergeAttrsList (map (output: let
					base = "backdrop/screen0/monitor${output}/workspace0";
				in {
					"${base}/last-image" = wallpaper;
					# 5 = zoomed, same as plasma's default "PreserveAspectCrop"
					"${base}/image-style" = 5;
				})
				outputs);
		};
	};
}
