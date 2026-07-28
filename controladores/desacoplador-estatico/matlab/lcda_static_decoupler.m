function design = lcda_static_decoupler(A,B,C,D,options)
%LCDA_STATIC_DECOUPLER Compute a steady-state MIMO decoupling map.
% H0 = -C*(A\B) + D and Kd = H0\I.

arguments
    A (:,:) double {mustBeFinite}
    B (:,:) double {mustBeFinite}
    C (:,:) double {mustBeFinite}
    D (:,:) double {mustBeFinite}
    options.ConditionLimit (1,1) double {mustBePositive,mustBeFinite} = 1e10
end

n = size(A,1);
if size(A,2) ~= n || size(B,1) ~= n || size(C,2) ~= n || ...
        size(D,1) ~= size(C,1) || size(D,2) ~= size(B,2)
    error("LCDA:Controller:DimensionMismatch", ...
        "A, B, C and D dimensions are not compatible.");
end

steadyStateGain = -C*(A\B) + D;
if size(steadyStateGain,1) ~= size(steadyStateGain,2)
    error("LCDA:Controller:NonSquareSteadyStateGain", ...
        "The steady-state gain must be square to compute a decoupler.");
end

conditionNumber = cond(steadyStateGain);
if ~isfinite(conditionNumber) || conditionNumber > options.ConditionLimit
    error("LCDA:Controller:IllConditionedSteadyStateGain", ...
        "Steady-state gain condition number %.6g exceeds %.6g.", ...
        conditionNumber,options.ConditionLimit);
end

decoupler = steadyStateGain\eye(size(steadyStateGain));
design = struct( ...
    "H0",steadyStateGain, ...
    "Kd",decoupler, ...
    "condition_number",conditionNumber, ...
    "identity_residual_inf",norm(steadyStateGain*decoupler- ...
        eye(size(steadyStateGain)),inf), ...
    "interface_version","lcda-static-decoupler-v1");
end
