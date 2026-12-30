{config, ...}: {
	sops = {
		secrets = {
			ddns_env = {
				format = "dotenv";
				sopsFile = ./ddns.env;
				restartUnits = ["cloudflare-ddns.service"];
			};
		};
	};
	services = {
		cloudflare-ddns = {
			enable = true;
			credentialsFile = config.sops.secrets.ddns_env.path;
			# empty list to keep real domains encrypted in ./ddns.env
			ip4Domains = [];
			provider = {
				ipv6 = "none";
			};
		};
	};
}
