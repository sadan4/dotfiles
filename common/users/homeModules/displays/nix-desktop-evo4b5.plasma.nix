let
	makePanel = import ./_makePanel.nix;
in {
	programs = {
		plasma = {
			panels =
				[]
				++ (makePanel {screen = 0;})
				++ (makePanel {screen = 1;})
				++ (makePanel {screen = 2;});
			configFile = {
				"plasmashellrc" = {
					# Monitor display numbers
					# Seems to be the same order as screen priorities in settings > display & monitor > display configuration
					# also seems to be the same as the ctrc value from the xrandr config
					"ScreenConnectors" = {
						"0" = "DisplayPort-1";
						"1" = "HDMI-A-0";
						"2" = "DisplayPort-0";
						"3" = "DisplayPort-2";
					};
				};
			};
		};
	};
}
