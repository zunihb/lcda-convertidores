function design = lcda_design_dc_cascade(cfg,ipv)
%LCDA_DESIGN_DC_CASCADE Design DC-link and PV-current PI gains.

arguments
    cfg (1,1) struct
    ipv (:,1) double {mustBeFinite,mustBeNonnegative}
end

required = ["Cdc","Vdc","Rdc","Ldc","k_pv_curve","Ipv_max", ...
    "zeta_v","f_v","zeta_pv","f_pv"];
missing = required(~isfield(cfg,required));
if ~isempty(missing)
    error("LCDA:Controller:MissingConfiguration", ...
        "Missing configuration fields: %s",strjoin(missing,", "));
end
if any(ipv >= cfg.Ipv_max)
    error("LCDA:Controller:InvalidPvCurrent", ...
        "Every ipv value must be lower than Ipv_max.");
end

omegaV = 2*pi*cfg.f_v;
dcDamping = 2*cfg.Vdc/cfg.Rdc;
kpVdc = 2*cfg.zeta_v*omegaV*cfg.Cdc*cfg.Vdc-dcDamping;
kiVdc = omegaV^2*cfg.Cdc*cfg.Vdc;

omegaPv = 2*pi*cfg.f_pv;
aPv = -cfg.k_pv_curve./(cfg.Ldc*(cfg.Ipv_max-ipv));
bPv = cfg.Vdc/cfg.Ldc;
kpIpv = (2*cfg.zeta_pv*omegaPv+aPv)./bPv;
kiIpv = repmat(omegaPv^2/bPv,size(ipv));

design = struct( ...
    "dc_link",struct("kp",kpVdc,"ki",kiVdc, ...
        "bandwidth_hz",cfg.f_v,"damping",cfg.zeta_v), ...
    "pv_current",table(ipv,aPv,repmat(bPv,size(ipv)),kpIpv,kiIpv, ...
        VariableNames=["ipv_a","a_pv","b_pv","kp","ki"]), ...
    "interface_version","lcda-dc-cascade-v1");
end
