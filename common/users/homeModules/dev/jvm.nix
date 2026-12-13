{pkgs, ...}: 
{
	imports = [
		./ide/jb/idea.nix
		./ide/jb/androidStudio.nix
		../../../../customPackages
	];
	home = {
		packages = with pkgs; [
			jadx
			cpkg.jitwatch
			gradle
			gradle-completion
			kotlin
			bazel_8
		];
	};
	programs = {
		java = {
			enable = true;
			package = pkgs.temurin-bin-21;
		};
	};
}
