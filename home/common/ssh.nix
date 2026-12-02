{ config, pkgs, ... }:

{
	programs.ssh = {
		enable = true;
		enableDefaultConfig = false;
		settings = {
			# Forward X11 by default to our own machines, but untrusted (same as
			# `ssh -Y`), so a compromised host can't snoop on or inject into the
			# local X session. `ssh -X` still overrides to trusted per-session.
			"khonsu ptah anubis bes seth sobek wsl *.lennihein.com *.ts.net" = {
				ForwardX11 = true;
				ForwardX11Trusted = false;
			};
		};
	};
}
