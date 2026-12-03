{pkgs, ...}: {
	home = {
		packages = with pkgs; [
			ghidra
			binaryninja-free
		];
	};
}
