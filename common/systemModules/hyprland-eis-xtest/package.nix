{
	lib,
	cmake,
	libei,
	hyprland,
	hyprlandPlugins,
}:
hyprlandPlugins.mkHyprlandPlugin {
	inherit hyprland;
	pluginName = "eis-xtest";
	version = "0.1";

	src = ./.;

	nativeBuildInputs = [cmake];
	buildInputs = [libei];

	meta = {
		description = "fix shitty x11 input handling in hyprland";
		platforms = lib.platforms.linux;
	};
}
