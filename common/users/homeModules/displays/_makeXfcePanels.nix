# xfce version of _makePanel.nix
# KDE puts three floating "fit" panels (left/center/right) on each screen; this does the same with
# three auto-sized panels snapped to the top-left, top-center and top-right of one output.
# xfce panels cant float off the edge, so they sit flush against it.
#
# Returns { panelIds, settings, configFiles }, merge them across outputs in the display file.
{
	# xrandr connector name
	output,
	# 0-based, keeps panel/plugin ids unique across outputs
	index,
	# only one system tray can exist per X screen, so only one output gets it
	tray ? false,
}: let
	uint = value: {
		type = "uint";
		inherit value;
	};
	firstId = index * 3 + 1;

	baseConfig = {
		inherit output;
		# 0 = horizontal
		mode = uint 0;
		size = uint 40;
		# fit: length is a percentage, length-adjust grows it to fit the plugins
		length = 1.0;
		length-adjust = true;
		# 0 = auto
		icon-size = uint 0;
		position-locked = true;
		# 0 = never hide
		autohide-behavior = uint 0;
		# 0 = opaque, theme background
		background-style = uint 0;
		enable-struts = true;
	};

	sections = [
		{
			# 6 = top left
			snap = 6;
			plugins = [
				{
					# closest to kicker: cascading menu with search
					type = "applicationsmenu";
					settings = {
						button-icon = "nix-snowflake-white";
						show-button-title = false;
					};
				}
			];
		}
		{
			# 9 = top center
			snap = 9;
			plugins = [
				{
					# icon-only taskbar with pinned launchers, closest to iconTasks
					type = "docklike";
					settings = {};
					# docklike keeps its config in an rc file instead of xfconf
					# desktop file ids, same list as _makePanel.nix
					# plain string because nix doesnt strip tab indentation from ''strings''
					rc = "[user]\npinned=brave-browser;spotify;kitty;vesktop;\n";
				}
			];
		}
		{
			# 2 = top right
			snap = 2;
			plugins =
				(
					if tray
					then [
						{
							type = "systray";
							settings = {
								single-row = true;
								# hidden items go behind the arrow, like plasma's "hidden" tray items
								# Electron apps all have the same id, see: https://github.com/electron/electron/issues/40936
								hidden-items = [
									"chrome_status_icon_1"
									"vesktop_status_icon_1"
									"spotify-client"
									"flameshot"
								];
								hidden-legacy-items = [
									"spotify"
									"flameshot"
								];
							};
						}
					]
					else []
				)
				++ [
					{
						# plasma shows volume in the tray; nm-applet already shows up in the systray
						type = "pulseaudio";
						settings = {
							# every instance grabs the volume keys otherwise
							enable-keyboard-shortcuts = tray;
							enable-multimedia-keys = tray;
						};
					}
					{
						type = "clock";
						settings = {
							# 2 = digital
							mode = uint 2;
							# 3 = time only, date is in the tooltip
							digital-layout = uint 3;
							digital-time-format = "%-I:%M %p";
							digital-time-font = "ComicShannsMono Nerd Font Mono 14";
						};
					}
				];
		}
	];

	panelIds = builtins.genList (n: firstId + n) (builtins.length sections);

	mkPanel = panelId: section: let
		pluginIds = builtins.genList (n: panelId * 10 + n + 1) (builtins.length section.plugins);
		panelBase = "panels/panel-${toString panelId}";
		panelSettings =
			builtins.listToAttrs (map (name: {
					name = "${panelBase}/${
						if name == "output"
						then "output-name"
						else name
					}";
					value = baseConfig.${name};
				}) (builtins.attrNames baseConfig))
			// {
				"${panelBase}/position" = "p=${toString section.snap};x=0;y=0";
				"${panelBase}/plugin-ids" = pluginIds;
			};
		pluginSettings = builtins.foldl' (acc: pair: let
			pluginBase = "plugins/plugin-${toString pair.id}";
		in
			acc
			// {"${pluginBase}" = pair.plugin.type;}
			// builtins.listToAttrs (map (name: {
					name = "${pluginBase}/${name}";
					value = pair.plugin.settings.${name};
				}) (builtins.attrNames pair.plugin.settings))) {} (builtins.genList (n: {
				id = builtins.elemAt pluginIds n;
				plugin = builtins.elemAt section.plugins n;
			}) (builtins.length pluginIds));
		configFiles = builtins.listToAttrs (builtins.concatLists (builtins.genList (n: let
				plugin = builtins.elemAt section.plugins n;
			in
				if plugin ? rc
				then [
					{
						name = "xfce4/panel/${plugin.type}-${toString (builtins.elemAt pluginIds n)}.rc";
						value = {
							text = plugin.rc;
							# the plugin replaces the symlink with a real file when you change something in its settings
							force = true;
						};
					}
				]
				else []) (builtins.length pluginIds)));
	in {
		settings = panelSettings // pluginSettings;
		inherit configFiles;
	};

	panels = builtins.genList (n: mkPanel (builtins.elemAt panelIds n) (builtins.elemAt sections n)) (builtins.length sections);
in {
	inherit panelIds;
	settings = builtins.foldl' (acc: p: acc // p.settings) {} panels;
	configFiles = builtins.foldl' (acc: p: acc // p.configFiles) {} panels;
}
