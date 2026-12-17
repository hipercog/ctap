function S = struct_filter(S, Filt)
% struct_filter - Filter an element-by-element organized struct of data
%
% Description:
%   Selects a subset of rows from an element-by-element organized struct
%   based on a filter Filt. Rows that match all filtering criteria are
%   returned i.e. multiple filtering criteria are combined using AND.
%
% Syntax:
%   S = struct_filter(S, Filt);
%
% Inputs:
%   S         struct, element-by-element organized struct of data
%   Filt      struct, a struct of filtering criteria (see examples)
%
% Outputs:
%   S         struct, element-by-element organized struct of data with a 
%               subset of rows matching Filt. 
%
% Examples:
%   S.a = 1:3;
%   S.b = {'d1','d2', 'd3'};
%   S = structconv(S); %to element-by-element organization
%
%   clear Filt; %just to make sure
%   Filt.a = 1;
%   S2 = struct_filter(S, Filt)
%
%   clear Filt;
%   Filt.b = {'d2','d3'};
%   S3 = struct_filter(S, Filt)
%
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
%TODO (feature-request): make it possible to filter also plane-organized structs using structconv()

%% Check input
if size(S,1)==1
    % S should be of size dlen x 1, not 1 x dlen
    S = S';
end

if isempty(S)
   error('struct_filter:emptyInput','The input struct S is empty. Cannot compute.'); 
end

if isempty(Filt)
   error('struct_filter:emptyInput','The input struct Filt is empty. Cannot compute.'); 
end


%% Select cases (filtering)
% Creates the variable 'match' based on filtering selections passed by
% input variable 'filt'
dlen = numel(S);

ffnames = fieldnames(Filt);
n_ff = length(ffnames);

if n_ff >= 1

    select = false(dlen, n_ff); %temporary storage of filtering results
    for i = 1:n_ff 
        if ~isfield(S, ffnames{i})
            warning('struct_filter:badField'...
                , 'Filter field ''%s'' is not a field of S.', ffnames{i});
            select(:,i) = true;
            continue
        end
        svals = {S.(ffnames{i})};              % one cell per row of S
        fvals = as_cell(Filt.(ffnames{i}));    % one cell per filter value
        if all(cellfun(@is_num_scalar, svals)) &&...
           all(cellfun(@is_num_scalar, fvals))
            % pure numeric comparison
            select(:,i) = ismember([svals{:}], [fvals{:}]);
        else
            % mixed or non-numeric: compare on char representations
            select(:,i) = ismember(cellfun(@to_char, svals, 'Un', 0)...
                                 , cellfun(@to_char, fvals, 'Un', 0));
        end
    end

    %select cases that meet all criteria (logical AND)
    match = sum(select, 2) == size(select, 2); 
    
else
    disp('getgroup: No fields found in ''Filt'', selecting all cases.');
    match = true(dlen,1);
end


S = S(match);

end


%% Subfunctions
% split any value into a cell array with one element per filter value
function c = as_cell(v)
    if iscell(v)
        c = v(:)';
    elseif ischar(v)
        c = {v};
    elseif isnumeric(v) || islogical(v) || isstring(v) || iscategorical(v)
        c = num2cell(v(:)');
    else
        c = {v};
    end
end

function tf = is_num_scalar(v)
    tf = (isnumeric(v) || islogical(v)) && isscalar(v);
end

% convert any value to its char-vector representation
function c = to_char(v)
    if ischar(v)
        c = v;
    elseif isnumeric(v) || islogical(v)
        c = num2str(v); % NB: char(5) gives the control char, not '5'
    elseif isstring(v) || iscategorical(v) || isdatetime(v) || isduration(v)
        c = char(v);
    elseif iscell(v)
        c = strjoin(cellfun(@to_char, v(:)', 'UniformOutput', false), ' ');
    else
        c = char(string(v));
    end
    c = reshape(c, 1, []);
end
