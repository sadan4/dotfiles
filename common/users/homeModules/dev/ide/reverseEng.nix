{pkgs, ...}: {
	home = {
		packages = with pkgs; [
			ghidra
			# something something license cant be packaged
			ida-free
			binaryninja-free
		];
	};
}
