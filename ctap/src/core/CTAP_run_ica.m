function [EEG, Cfg] = CTAP_run_ica(EEG, Cfg)
%CTAP_run_ida - Run ICA decompositions
%
% Description:
%
%
% Syntax:
%   [EEG, Cfg] = CTAP_run_ica(EEG, Cfg;
%
% Inputs:
%   EEG         struct, EEGLAB structure
%   Cfg         struct, CTAP configuration structure
%   Cfg.ctap.run_ica:
%   .method         string, ICA method to use, default: 'fastica'
%   .channelTypes   cellstring, List of channel types to include,
%                   default:  {'EEG'  'EOG'}
%   .overwrite      logical, Should existing ICA decomposition be overwritten?
%                   default: true
%   .plot           logical, Should quality control figures be plotted,
%                   default: Cfg.grfx.on
%
% Outputs:
%   EEG         struct, EEGLAB structure modified by this function
%   Cfg         struct, Cfg struct is updated by parameters,values actually used
%
% Notes: 
%
% See also:  
%
% Copyright(c) 2015 FIOH:
% Benjamin Cowley (Benjamin.Cowley@ttl.fi), Jussi Korpela (jussi.korpela@ttl.fi)
%
% This code is released under the MIT License
% http://opensource.org/licenses/mit-license.php
% Please see the file LICENSE for details.
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

%% Set optional arguments
Arg.method = 'fastica';
Arg.channelTypes = {'EEG' 'EOG'};
Arg.overwrite = true;
Arg.plot = Cfg.grfx.on; %plot settings follow global flag, unless specified by user!
Arg.filter = '';

% Override defaults with user parameters
if isfield(Cfg.ctap, 'run_ica')
    Arg = joinstruct(Arg, Cfg.ctap.run_ica);
end


%% ASSIST
chind = get_eeg_inds(EEG, Arg.channelTypes);

if Arg.overwrite && ~isempty(EEG.icaweights)
    EEG.icaweights = [];
    EEG.icasphere = [];
    EEG.icawinv = [];
    EEG.icachansind = [];
end

if ~isempty(Arg.filter)
    EEGtmp = EEG;
    filt_params = struct2pairs(Arg.filter);
    EEG = pop_eegfiltnew(EEG, filt_params{:});
end

% Convert Arg struct to key-value pairs for pop_runica
pass_args = rmfield(Arg, ...
    {'method', 'channelTypes', 'overwrite', 'plot', 'filter'});
argFields = fieldnames(pass_args);
argValues = struct2cell(pass_args);
pass_args = [argFields'; argValues'];
pass_args = pass_args(:)';


%% CORE
% call the CHOSEN method
switch Arg.method
    case 'fastica'
        if ~exist('fastica', 'file')
            error('CTAP_run_ica:bad_method',...
                    'FastICA method not found on path, aborting')
        end
        EEG = pop_runica(EEG, 'icatype', 'fastica',...
                        'chanind', Arg.channelTypes...
                        , pass_args{:} );
               
        
    case 'infomax'
        EEG = pop_runica(EEG, 'chanind', Arg.channelTypes,...
                        'extended', 1,...
                        'interupt', 'on',...
                        'stop', 1E-7...
                        , pass_args{:} );

    case 'jade'
        EEG = pop_runica(EEG, 'icatype', 'jader',...
                        'chanind', Arg.channelTypes,...
                        'extended', 1,...
                        'interupt', 'on',...
                        'stop', 1E-7...
                        , pass_args{:} );
        
    otherwise
        % Pass additional arguments dynamically to pop_runica and roll the dice!!
        EEG = pop_runica(EEG, 'icatype', Arg.method ...
                        , 'chanind', Arg.channelTypes ...
                        , pass_args{:});
end

if exist('EEGtmp', 'var')
    EEGtmp.icaweights = EEG.icaweights;
    EEGtmp.icasphere = EEG.icasphere;
    EEGtmp.icawinv = EEG.icawinv;
    EEGtmp.icachansind = EEG.icachansind;
    EEGtmp.icaact = [];
    EEG = EEGtmp;
end


%% ERROR/REPORT
Cfg.ctap.run_ica = Arg;

msg = myReport( {'Made ICA components for -' EEG.setname '- by ' Arg.method});
%myReport(msg, Cfg.env.logFile)

EEG.CTAP.history(end+1) = create_CTAP_history_entry(msg, mfilename, Arg);


%% QUALITY CONTROL
if Arg.plot
    %% Plot scalp maps of all components for reference
    titleStr = sprintf('%s--independent components', EEG.setname);
    comps = 1:size(EEG.icawinv, 2);

    figH = ctap_ic_topoplot(EEG, comps...
        , 'savepath', get_savepath(Cfg, mfilename, 'qc')...
        , 'savename', EEG.CTAP.measurement.casename...
        , 'topotitle', titleStr...
        , 'topoplot', {'plotchans', chind}...
        , 'visible', 'off'); %#ok<NASGU>
end
