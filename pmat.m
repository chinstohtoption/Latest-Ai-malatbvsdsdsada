function pmat
% PMAT (programmatic, single-file)
% Self-contained photometry GUI with multi-event overlays and PETH/AUC export.
% Requires TDT's TDTbin2mat on the path for direct block import (or use CSV import).

%% ── App state (all defaults) ──
s = struct( ...
    'Fs',              [], ...
    'Ts',              [], ...
    'Ch490',           [], ...
    'Ch405',           [], ...
    'MasterArray',     {{}}, ...          % {Event, Onset, Offset}
    'EventNames',      {{}}, ...
    'DataType',        'Single', ...
    'Prefix',          '', ...
    'LastDir',         pwd, ...
    'ColorMap',        containers.Map('KeyType','char','ValueType','any'), ...
    'HasData',         false, ...
    'StartBuffer',     2000, ...
    'EndBuffer',       2000, ...
    'AUCWindows',      [-5 -2.5; 0 2.5; 5 7.5; NaN NaN; NaN NaN; NaN NaN], ...
    'Pre',             5, ...
    'Post',            10, ...
    'BLStart',         5, ...
    'BLWidth',         5, ...
    'BinMS',           100, ...
    'EventOverlayDur', 5, ...
    'TickSelections',  {{}} , ...
    'CropHeadS',       0, ...
    'CropTailS',       0 ...
);

%% ── Figure & layout ──
f = figure('Name','The Barker Lab pMAT v1.2 (programmatic)', ...
    'Color','w','NumberTitle','off','MenuBar','none', ...
    'Position',[60 90 1220 630]);

% Panels
pTop    = uipanel(f,'Units','pixels','Position',[10 580 1200 40],'BorderType','none','BackgroundColor','w');
pOpts   = uipanel(f,'Title','Options','FontWeight','bold','Units','pixels', ...
                  'Position',[10 375 610 195],'BackgroundColor','w');
pExport = uipanel(f,'Title','Export Data','FontWeight','bold','Units','pixels', ...
                  'Position',[10 160 300 205],'BackgroundColor','w');
pPlot   = uipanel(f,'Title','Plot Trace Data','FontWeight','bold','Units','pixels', ...
                  'Position',[320 160 300 205],'BackgroundColor','w');
pPETH   = uipanel(f,'Title','Peri-Event Time Histograms (PETH)','FontWeight','bold','Units','pixels', ...
                  'Position',[630 80 580 490],'BackgroundColor','w');

% Top: load buttons + path
uicontrol(pTop,'Style','pushbutton','String','Load Single TDT Data','FontWeight','bold', ...
    'Position',[10 5 160 30],'Callback',@onLoadTDT);
txtPath = uicontrol(pTop,'Style','text','String','', 'HorizontalAlignment','left', ...
    'BackgroundColor','w','Position',[180 8 430 25]);
uicontrol(pTop,'Style','pushbutton','String','Copy File Path','Position',[620 5 100 30], ...
    'Callback',@(h,~) clipboard('copy', get(txtPath,'String')));
uicontrol(pTop,'Style','pushbutton','String','Run All Selections','FontWeight','bold', ...
    'Position',[740 5 150 30],'Callback',@onRunAll);

% Import menu (CSV)
mFile = uimenu(f,'Label','Import');
uimenu(mFile,'Label','Import Signals CSV (Time,490,405)', 'Callback',@onImportSignalsCSV);
uimenu(mFile,'Label','Import Events CSV (Event,Onset,Offset)', 'Callback',@onImportEventsCSV);

%% Options
uicontrol(pOpts,'Style','text','String','Set File Name Prefix','Position',[15 150 120 18], ...
    'BackgroundColor','w','HorizontalAlignment','left');
edtPrefix = uicontrol(pOpts,'Style','edit','String',s.Prefix,'Position',[15 130 210 22], ...
    'BackgroundColor','w','Callback',@(h,~) setPrefix());
uicontrol(pOpts,'Style','text','String','ex. "Prefix_ControlPlot.jpg"', ...
    'Position',[15 105 200 18],'BackgroundColor','w','HorizontalAlignment','left');

uicontrol(pOpts,'Style','pushbutton','String','Default Settings','Position',[240 130 120 24], ...
    'Callback',@onDefaults);
uicontrol(pOpts,'Style','pushbutton','String','Save Current Settings','Position',[370 130 150 24], ...
    'Callback',@onSaveSettings);
uicontrol(pOpts,'Style','pushbutton','String','Load User Settings','Position',[370 100 150 24], ...
    'Callback',@onLoadSettings);

% Baseline
uipanel(pOpts,'Title','Baseline Sampling Window','Units','pixels','Position',[240 10 280 80]);
uicontrol(pOpts,'Style','text','String','Sample Start (s)','Position',[250 60 100 18],'BackgroundColor','w');
edtBLStart = uicontrol(pOpts,'Style','edit','String',num2str(s.BLStart),'Position',[355 58 40 22], ...
    'BackgroundColor','w','Callback',@(h,~) setBLStart());
uicontrol(pOpts,'Style','text','String','Window (s)','Position',[405 60 70 18],'BackgroundColor','w');
edtBLWidth = uicontrol(pOpts,'Style','edit','String',num2str(s.BLWidth),'Position',[475 58 40 22], ...
    'BackgroundColor','w','Callback',@(h,~) setBLWidth());

% Bin/buffers
uicontrol(pOpts,'Style','text','String','Bin (ms)','Position',[15 70 60 18],'BackgroundColor','w');
edtBin = uicontrol(pOpts,'Style','edit','String',num2str(s.BinMS),'Position',[75 68 60 22], ...
    'BackgroundColor','w','Callback',@(h,~) setBin());
uicontrol(pOpts,'Style','text','String','Start buffer (samples)','Position',[15 40 140 18],'BackgroundColor','w');
edtStartBuf = uicontrol(pOpts,'Style','edit','String',num2str(s.StartBuffer),'Position',[155 38 60 22], ...
    'BackgroundColor','w','Callback',@(h,~) setStartBuf());
uicontrol(pOpts,'Style','text','String','End buffer (samples)','Position',[15 15 140 18],'BackgroundColor','w');
edtEndBuf = uicontrol(pOpts,'Style','edit','String',num2str(s.EndBuffer),'Position',[155 13 60 22], ...
    'BackgroundColor','w','Callback',@(h,~) setEndBuf());

% Crop
uicontrol(pOpts,'Style','text','String','Crop Head (s)','Position',[525 70 80 18],'BackgroundColor','w');
edtCropHead = uicontrol(pOpts,'Style','edit','String',num2str(s.CropHeadS),'Position',[610 68 40 22], ...
    'BackgroundColor','w','Callback',@(h,~) setCropHead());
uicontrol(pOpts,'Style','text','String','Crop Tail (s)','Position',[525 45 80 18],'BackgroundColor','w');
edtCropTail = uicontrol(pOpts,'Style','edit','String',num2str(s.CropTailS),'Position',[610 43 40 22], ...
    'BackgroundColor','w','Callback',@(h,~) setCropTail());
uicontrol(pOpts,'Style','pushbutton','String','Apply Crop','Position',[530 15 120 24], ...
    'Callback',@onApplyCrop);

%% Export panel
ckSig   = uicontrol(pExport,'Style','checkbox','String','Photometry Signals', 'Value',1, ...
                    'Position',[10 165 200 18],'BackgroundColor','w');
ckAllEv = uicontrol(pExport,'Style','checkbox','String','All Event Data', 'Value',0, ...
                    'Position',[10 145 200 18],'BackgroundColor','w');
ckIndEv = uicontrol(pExport,'Style','checkbox','String','Individual Event Data:', 'Value',0, ...
                    'Position',[10 125 200 18],'BackgroundColor','w');

lbExportEv = uicontrol(pExport,'Style','listbox','String',{'(upload data first)'}, ...
    'Max',100,'Min',0,'Position',[10 40 200 85],'BackgroundColor','w');

uicontrol(pExport,'Style','pushbutton','String','Select/Deselect All','Position',[10 10 120 24], ...
    'Callback',@(h,~) toggleAll(lbExportEv));
uicontrol(pExport,'Style','pushbutton','String','Save CSV File','Position',[150 10 120 24], ...
    'Callback',@onExportCSV);

%% Plot Trace panel
ckPlotSig  = uicontrol(pPlot,'Style','checkbox','String','Signal Channel','Position',[10 165 140 18],'BackgroundColor','w');
ckPlotCtrl = uicontrol(pPlot,'Style','checkbox','String','Control Channel','Position',[10 145 140 18],'BackgroundColor','w');
ckSigVsCtrl= uicontrol(pPlot,'Style','checkbox','String','Signal vs. Control','Position',[10 125 140 18],'BackgroundColor','w');
ckSigFit   = uicontrol(pPlot,'Style','checkbox','String','Signal vs. Fitted Control','Position',[10 105 170 18],'BackgroundColor','w');
ckDeltaF   = uicontrol(pPlot,'Style','checkbox','String','Delta F/F','Position',[10 85 140 18],'BackgroundColor','w');
ckZ        = uicontrol(pPlot,'Style','checkbox','String','Normalized Delta F/F','Position',[10 65 170 18],'BackgroundColor','w','Value',1);
ckTight    = uicontrol(pPlot,'Style','checkbox','String','Tight Y-scale','Position',[10 15 120 18],'BackgroundColor','w','Value',1);  % NEW

uicontrol(pPlot,'Style','pushbutton','String','Select/Deselect All','Position',[10 35 140 24], ...
    'Callback',@(h,~) plotToggleAll());

uicontrol(pPlot,'Style','text','String','Plot Event Ticks','Position',[170 165 120 18],'BackgroundColor','w');
lbTicks = uicontrol(pPlot,'Style','listbox','String',{'(upload data first)'}, ...
    'Max',100,'Min',0, 'Position',[170 65 120 100],'BackgroundColor','w', ...
    'Callback',@(h,~) setTickSelection());
uicontrol(pPlot,'Style','pushbutton','String','Plot & Save','FontWeight','bold', ...
    'Position',[170 35 120 24],'Callback',@onPlotWholeTrace);

%% PETH panel
uicontrol(pPETH,'Style','text','String','Select Event','Position',[10 450 100 18],'BackgroundColor','w');
lbPethEv = uicontrol(pPETH,'Style','listbox','String',{'(upload data first)'},'Max',1,'Min',0, ...
    'Position',[10 360 200 90],'BackgroundColor','w');

uicontrol(pPETH,'Style','text','String','Pre (s)','Position',[220 450 45 18],'BackgroundColor','w');
edtPre  = uicontrol(pPETH,'Style','edit','String',num2str(s.Pre),'Position',[265 448 40 22], ...
                    'BackgroundColor','w','Callback',@(h,~) setPre());
uicontrol(pPETH,'Style','text','String','Post (s)','Position',[315 450 50 18],'BackgroundColor','w');
edtPost = uicontrol(pPETH,'Style','edit','String',num2str(s.Post),'Position',[365 448 40 22], ...
                    'BackgroundColor','w','Callback',@(h,~) setPost());

uicontrol(pPETH,'Style','text','String','Set AUC/Peak Time Window','FontWeight','bold', ...
    'Position',[10 330 200 18],'BackgroundColor','w');
colNames = {'Start (s)','End (s)','AUC (z-score)','Peak (z-score)'};
tblAUC = uitable(pPETH,'Data',[s.AUCWindows nan(size(s.AUCWindows,1),2)], ...
    'ColumnName',colNames, 'ColumnEditable',[true true false false], ...
    'ColumnWidth',{70 70 100 100}, 'Position',[10 205 360 120]);

uicontrol(pPETH,'Style','pushbutton','String','Calculate AUC/Peak Values', ...
    'Position',[10 175 170 24],'Callback',@onCalcAUC);

ckPZ   = uicontrol(pPETH,'Style','checkbox','String','Z-Score PETH','Position',[400 440 150 18],'BackgroundColor','w','Value',1);
ckPDF  = uicontrol(pPETH,'Style','checkbox','String','Trial-Based ΔF/F PETH','Position',[400 420 170 18],'BackgroundColor','w');
ckETr  = uicontrol(pPETH,'Style','checkbox','String','Export Trial Trace Data','Position',[400 400 170 18],'BackgroundColor','w');
ckEAvg = uicontrol(pPETH,'Style','checkbox','String','Export Average Trace Data','Position',[400 380 180 18],'BackgroundColor','w');

axes('Parent',pPETH,'Units','pixels','Position',[10 10 550 150],'Box','on'); %#ok<NASGU>

%% ── Callbacks / setters ──
    function setPrefix,   s.Prefix = strtrim(get(edtPrefix,'String')); end
    function setBLStart,  v = str2double(get(edtBLStart,'String')); if ~isfinite(v)||v<=0, v=5; end,  s.BLStart=v; set(edtBLStart,'String',num2str(v)); end
    function setBLWidth,  v = str2double(get(edtBLWidth,'String')); if ~isfinite(v)||v<=0, v=5; end,  s.BLWidth=v; set(edtBLWidth,'String',num2str(v)); end
    function setBin,      v = round(str2double(get(edtBin,'String'))); if ~isfinite(v)||v<=0, v=100; end, s.BinMS=v; set(edtBin,'String',num2str(v)); end
    function setStartBuf, v = round(str2double(get(edtStartBuf,'String'))); if ~isfinite(v)||v<0, v=2000; end, s.StartBuffer=v; set(edtStartBuf,'String',num2str(v)); end
    function setEndBuf,   v = round(str2double(get(edtEndBuf,'String')));   if ~isfinite(v)||v<0, v=2000; end, s.EndBuffer=v; set(edtEndBuf,'String',num2str(v)); end
    function setPre,      v = str2double(get(edtPre,'String'));  if ~isfinite(v)||v<=0, v=5;  end, s.Pre=v;  set(edtPre,'String',num2str(v)); end
    function setPost,     v = str2double(get(edtPost,'String')); if ~isfinite(v)||v<=0, v=10; end, s.Post=v; set(edtPost,'String',num2str(v)); end
    function setCropHead, v = str2double(get(edtCropHead,'String')); if ~isfinite(v)||v<0, v=0; end, s.CropHeadS=v; set(edtCropHead,'String',num2str(v)); end
    function setCropTail, v = str2double(get(edtCropTail,'String')); if ~isfinite(v)||v<0, v=0; end, s.CropTailS=v; set(edtCropTail,'String',num2str(v)); end

    function onApplyCrop(~,~)
        if ~s.HasData || isempty(s.Ts), return; end
        head = max(0, s.CropHeadS); tail = max(0, s.CropTailS);
        keep = s.Ts >= (s.Ts(1)+head) & s.Ts <= (s.Ts(end)-tail);
        s.Ts    = s.Ts(keep);
        s.Ch490 = s.Ch490(keep);
        s.Ch405 = s.Ch405(keep);
        if ~isempty(s.MasterArray)
            on  = cellfun(@double, s.MasterArray(:,2));
            keepEv = on >= (s.Ts(1)) & on <= (s.Ts(end));
            s.MasterArray = s.MasterArray(keepEv,:);
            s.EventNames  = unique(cellstr(string(s.MasterArray(:,1))));
            refreshEventLists();
        end
    end

    function plotToggleAll
        vals = [get(ckPlotSig,'Value'), get(ckPlotCtrl,'Value'), get(ckSigVsCtrl,'Value'), ...
                get(ckSigFit,'Value'), get(ckDeltaF,'Value'), get(ckZ,'Value')];
        set([ckPlotSig ckPlotCtrl ckSigVsCtrl ckSigFit ckDeltaF ckZ],'Value', double(any(~vals)) + 0*vals);
    end

    function setTickSelection
        strs = get(lbTicks,'String'); if ischar(strs), strs = cellstr(strs); end
        idx  = get(lbTicks,'Value'); if isempty(idx) && ~isempty(strs), idx = 1; end
        s.TickSelections = strs(idx);
    end

%% ── Load / import ──
    function onLoadTDT(~,~)
        s.MasterArray = {}; s.EventNames = {}; s.ColorMap = containers.Map('KeyType','char','ValueType','any');
        s.HasData = false; set(txtPath,'String','');

        fold = uigetdir(s.LastDir,'Open TDT Block Folder'); if isequal(fold,0), return; end
        s.LastDir = fold;
        try
            set(f,'Pointer','watch'); drawnow;
            if exist('TDTbin2mat','file')==2
                data = TDTbin2mat(fold);
            else
                error('pmat:TDTMissing','TDTbin2mat not found on path.');
            end
            s = chooseAndReadStreams(s, data, s.StartBuffer, s.EndBuffer); % prompts for streams
            [s.MasterArray, s.EventNames] = buildEventsFromEpocs(data, s.EventOverlayDur);
            s.HasData = true; set(txtPath,'String',fold);
            refreshEventLists();
        catch E
            warndlg(sprintf('%s: %s',E.identifier,E.message), 'Load Error');
        end
        set(f,'Pointer','arrow'); drawnow;
    end

    function onImportSignalsCSV(~,~)
        [file, path] = uigetfile({'*.csv','CSV'}, 'Open Recording File'); if isequal(file,0), return; end
        try
            set(f,'Pointer','watch'); drawnow;
            T = readtable(fullfile(path,file)); % Time, 490, 405
            s.Ts    = T{:,1};
            s.Fs    = 1/mean(diff(s.Ts));
            EndIdx  = max(1, numel(s.Ts)-s.EndBuffer);
            StartIdx= min(numel(s.Ts), 1+s.StartBuffer);
            s.Ts    = s.Ts(StartIdx:EndIdx);
            s.Ch490 = T{StartIdx:EndIdx,2};
            s.Ch405 = T{StartIdx:EndIdx,3};
            s.HasData = true; s.LastDir = path; set(txtPath,'String',path);
            refreshEventLists();
        catch E
            warning('%s: %s',E.identifier,E.message);
            errordlg('Could not read signals CSV. Expect columns: Time, 490, 405','Import Error');
        end
        set(f,'Pointer','arrow'); drawnow;
    end

    % Tolerant Events CSV importer (headers optional / mixed delimiters)
    function onImportEventsCSV(~,~)
        [file, path] = uigetfile({'*.csv;*.tsv;*.txt','CSV/TSV/TXT'}, 'Open Event/Behavior File');
        if isequal(file,0), return; end
        ff = fullfile(path,file);
        try
            set(f,'Pointer','watch'); drawnow;

            try
                opts = detectImportOptions(ff,'Delimiter',{',',';','\t'});
                if isprop(opts,'VariableNamingRule'), opts.VariableNamingRule = 'preserve'; end
                opts = setvartype(opts,'string');
                opts.ExtraColumnsRule = 'ignore'; opts.EmptyLineRule = 'read';
                T = readtable(ff, opts);

                v = string(T.Properties.VariableNames);
                v = stripBOM(strtrim(lower(v)));

                eIdx  = findFirstMatch(v, ["event","events","name","type","behavior","behaviour","evt"]);
                onIdx = findFirstMatch(v, ["onset","start","time","starttime","t_on","begin","timestamp","stime"]);
                offIdx= findFirstMatch(v, ["offset","end","stop","endtime","t_off","finish","off","etime"]);

                if isempty(eIdx) || isempty(onIdx), error('pmat:NoHeaderMatch','fallback'); end

                ev  = cellstr(strtrim(string(T{:,eIdx})));
                on  = smartNum(T{:,onIdx});
                if isempty(offIdx)
                    off = on + s.EventOverlayDur;
                else
                    off = smartNum(T{:,offIdx});
                    bad = isnan(off); off(bad) = on(bad) + s.EventOverlayDur;
                end
            catch
                [ev,on,off] = readEventsLoose(ff, s.EventOverlayDur);
            end

            good = ~(isnan(on) | isnan(off) | strcmp(ev,''));
            ev   = ev(good); on = on(good); off = off(good);

            s.MasterArray = [ev num2cell(on) num2cell(off)];
            s.EventNames  = unique(ev);
            refreshEventLists();
            s.LastDir = path; set(txtPath,'String',path);

        catch E
            warning('%s: %s',E.identifier,E.message);
            errordlg(['Could not read events file. This importer accepts headers or none, ' ...
                      'commas/semicolons/tabs, quoted fields, decimal commas, and datetimes.'], 'Import Error');
        end
        set(f,'Pointer','arrow'); drawnow;
    end

%% ── Actions ──
    function onRunAll(~,~)
        if ~s.HasData, errordlg('Upload data first.','No Data'); return; end
        onPlotWholeTrace();
        onPlotPETH();
    end

    function onPlotWholeTrace(~,~)
        if ~s.HasData, errordlg('Upload data first.','No Data'); return; end
        [F490, F405, fitY, dff, z] = prepDeltaF(); %#ok<ASGLU>

        doSig   = get(ckPlotSig,'Value');
        doCtrl  = get(ckPlotCtrl,'Value');
        doBoth  = get(ckSigVsCtrl,'Value');
        doFit   = get(ckSigFit,'Value');
        doDF    = get(ckDeltaF,'Value');
        doZ     = get(ckZ,'Value');
        doTight = get(ckTight,'Value');     % NEW

        % ── LARGE canvas (also maximized to guarantee scale)
        fig = figure('Color','w','Name','Whole-session Trace', ...
                     'Position',[100 80 1600 900],'WindowState','maximized');
        ax = axes('Parent',fig); hold(ax,'on');
        set(ax,'FontSize',12,'LineWidth',1.1); grid(ax,'on'); grid(ax,'minor');

        % collect handles for explicit legend
        legH = gobjects(0,1); hMain = gobjects(0);

        % base traces
        if doSig,  h=plot(ax, s.Ts, s.Ch490, 'DisplayName','Signal');           legH(end+1)=h; hMain=h; end %#ok<AGROW>
        if doCtrl, h=plot(ax, s.Ts, s.Ch405, 'DisplayName','Control');          legH(end+1)=h; if isempty(hMain), hMain=h; end, end %#ok<AGROW>
        if doBoth
            h=plot(ax, s.Ts, s.Ch490, 'DisplayName','Signal');  legH(end+1)=h; hMain=h; %#ok<AGROW>
            h=plot(ax, s.Ts, s.Ch405, 'DisplayName','Control'); legH(end+1)=h; %#ok<AGROW>
        end
        if doFit
            h=plot(ax, s.Ts, s.Ch490, 'DisplayName','Signal');        legH(end+1)=h; hMain=h; %#ok<AGROW>
            h=plot(ax, s.Ts, fitY, 'DisplayName','Fitted Control');   legH(end+1)=h; %#ok<AGROW>
        end
        if doDF
            cla(ax); hold(ax,'on'); legH=gobjects(0,1);
            h=plot(ax, s.Ts, dff*100, 'LineWidth',1.1, 'DisplayName','% \DeltaF/F'); legH(end+1)=h; hMain=h;
            ylabel(ax, '% \DeltaF/F');
        end
        if doZ
            if ~doDF, cla(ax); hold(ax,'on'); legH=gobjects(0,1); end
            h=plot(ax, s.Ts, z, 'LineWidth',1.1, 'Color',[0 0.35 1], ...
                   'DisplayName','Normalized \DeltaF/F (z)'); legH(end+1)=h; hMain=h;
            ylabel(ax, 'Normalized \Delta F/F (z-score)');
        end

        xlabel(ax,'Time (Seconds)'); xlim(ax,[s.Ts(1) s.Ts(end)]); title(ax,'Whole-session Trace'); box(ax,'on');

        % ── Robust y-scaling (1–99% with padding)  ─────────────────────────
        if ~isempty(hMain) && isvalid(hMain) && doTight
            ydat = get(hMain,'YData'); ydat = ydat(isfinite(ydat));
            if ~isempty(ydat)
                p = prctile(ydat,[1 99]);
                if p(2)<=p(1), p = [min(ydat) max(ydat)]; end
                pad = 0.10*(p(2)-p(1)+eps);
                ylim(ax,[p(1)-pad p(2)+pad]);
            end
        end
        % ───────────────────────────────────────────────────────────────────

        % ── overlay event ticks + labels (robust + legend)
        evNames = s.EventNames; if ~isempty(s.TickSelections), evNames = s.TickSelections; end
        dummyH = gobjects(0,1);
        if ~isempty(s.MasterArray) && ~isempty(evNames)
            cols = lines(max(1,numel(evNames)));

            % add headroom for labels
            y = ylim(ax); ypad = 0.10*range(y); ylim(ax,[y(1) y(2)+ypad]);
            yTop = max(ylim(ax)) - 0.03*range(ylim(ax));

            for i = 1:numel(evNames)
                nm = char(evNames{i});
                if isKey(s.ColorMap,nm), c = s.ColorMap(nm); else, c = cols(i,:); s.ColorMap(nm)=c; end
                rows   = strcmp(string(s.MasterArray(:,1)), string(nm));
                onsets = cellfun(@double, s.MasterArray(rows,2)); onsets = onsets(:)';

                % dummy for legend
                dh = plot(ax,nan,nan,'-','Color',c,'LineWidth',1.2,'DisplayName',nm);
                dummyH(end+1) = dh; %#ok<AGROW>

                % ticks
                for x = onsets
                    plot(ax,[x x], ylim(ax), '-', 'Color', c, 'LineWidth',1.2, 'HandleVisibility','off');
                end

                % sparse labels (max ≈12 / event type)
                if ~isempty(onsets)
                    step = max(1, ceil(numel(onsets)/12));
                    xs   = onsets(1:step:end);
                    text(ax, xs, repmat(yTop, size(xs)), repmat({nm}, size(xs)), ...
                         'Rotation',90, 'HorizontalAlignment','right','VerticalAlignment','top', ...
                         'Color', c, 'FontSize',9, 'Interpreter','none', 'Clipping','on');
                end
            end
        end

        % explicit legend with all items
        lab = get(legH,'DisplayName'); if ischar(lab), lab={lab}; end
        legend(ax, [legH(:); dummyH(:)], [lab(:); evNames(:)], 'Location','eastoutside');
        FastPrint([s.Prefix '_WholeTrace']);
    end

    function onPlotPETH(~,~)
        if ~s.HasData, errordlg('Upload data first.','No Data'); return; end
        strs = get(lbPethEv,'String'); if ischar(strs), strs = cellstr(strs); end
        if isempty(strs) || strcmp(strs{1},'(upload data first)'), errordlg('No events available.','PETH'); return; end
        evName = strs{max(1,get(lbPethEv,'Value'))};
        [t, zAvg, dffAvg, ~, ~] = computePETH(evName, s.Pre, s.Post, s.BLStart, s.BLWidth, s.BinMS);

        figure('Color','w','Name','PETH','Position',[220 120 900 380]);
        tiledlayout(1,2,'Padding','compact','TileSpacing','compact')
        nexttile; hold on; plot(t, zAvg, 'LineWidth',1.5); ylabel('z-score'); title(['PETH z-score (' evName ')'],'Interpreter','none'); xline(0,'k-'); xlabel('Time (s)'); box on
        nexttile; hold on; plot(t, dffAvg*100, 'LineWidth',1.5); ylabel('% \DeltaF/F'); title(['PETH \DeltaF/F (' evName ')'],'Interpreter','none'); xline(0,'k-'); xlabel('Time (s)'); box on
        FastPrint([s.Prefix '_' sanitize(evName) '_PETH']);
    end

    function onCalcAUC(~,~)
        if ~s.HasData, errordlg('Upload data first.','No Data'); return; end
        strs = get(lbPethEv,'String'); if ischar(strs), strs = cellstr(strs); end
        if isempty(strs) || strcmp(strs{1},'(upload data first)'), errordlg('No events available.','AUC'); return; end
        evName = strs{max(1,get(lbPethEv,'Value'))};
        [t, zAvg, ~, ~, ~] = computePETH(evName, s.Pre, s.Post, s.BLStart, s.BLWidth, s.BinMS);
        win = tblAUC.Data(:,1:2); auc = nan(size(win,1),1); pk = auc;
        for i = 1:size(win,1)
            a = win{i,1}; b = win{i,2};
            if ~isnan(a) && ~isnan(b) && a<b
                idx = t>=a & t<=b;
                if any(idx), auc(i) = trapz(t(idx), zAvg(idx)); pk(i)  = max(zAvg(idx)); end
            end
        end
        tblAUC.Data(:,3) = num2cell(auc);
        tblAUC.Data(:,4) = num2cell(pk);
    end

    function onExportCSV(~,~)
        if ~s.HasData, errordlg('Upload data first.','No Data'); return; end
        outDir = fullfile(s.LastDir,'Data'); if ~exist(outDir,'dir'), mkdir(outDir); end
        if get(ckSig,'Value')
            T = table(s.Ts(:), s.Ch490(:), s.Ch405(:), 'VariableNames',{'Time','Signal','Control'});
            writetable(T, makeUnique(outDir, [prefixEv('Signals') '.csv']));
        end
        if get(ckAllEv,'Value') && ~isempty(s.MasterArray)
            T = cell2table(s.MasterArray, 'VariableNames',{'Event','Onset','Offset'});
            writetable(T, makeUnique(outDir, [prefixEv('AllEvents') '.csv']));
        end
        if get(ckIndEv,'Value') && ~isempty(s.MasterArray)
            strs = get(lbExportEv,'String'); if ischar(strs), strs = cellstr(strs); end
            idx = get(lbExportEv,'Value'); if isempty(idx), idx = 1; end
            for k = idx(:)'
                nm = strs{k};
                rows = strcmp(string(s.MasterArray(:,1)), string(nm));
                T = cell2table(s.MasterArray(rows,:), 'VariableNames',{'Event','Onset','Offset'});
                writetable(T, makeUnique(outDir, [prefixEv(nm) '_Events.csv']));
            end
        end
        msgbox('CSV export complete.','Done');
    end

    function onDefaults(~,~)
        s.Pre=5; s.Post=10; s.BLStart=5; s.BLWidth=5; s.BinMS=100;
        set(edtPre,'String','5'); set(edtPost,'String','10');
        set(edtBLStart,'String','5'); set(edtBLWidth,'String','5'); set(edtBin,'String','100');
        s.AUCWindows = [-5 -2.5; 0 2.5; 5 7.5; NaN NaN; NaN NaN; NaN NaN];
        tblAUC.Data = [s.AUCWindows nan(6,2)];
        set(edtPrefix,'String',''); s.Prefix='';
        s.CropHeadS=0; s.CropTailS=0; set(edtCropHead,'String','0'); set(edtCropTail,'String','0');
    end

    function onSaveSettings(~,~)
        [file,path] = uiputfile('PhotometryUserSettings.mat','Save Workspace Variables As'); if isequal(file,0), return; end
        UserSettings = struct('Pre',s.Pre,'Post',s.Post,'BLStart',s.BLStart,'BLWidth',s.BLWidth, ...
                              'Bin',s.BinMS,'AUCWindows',s.AUCWindows,'Prefix',s.Prefix,'LastDir',s.LastDir, ...
                              'CropHeadS',s.CropHeadS,'CropTailS',s.CropTailS);
        save(fullfile(path,file),'UserSettings');
    end

    function onLoadSettings(~,~)
        [file,path] = uigetfile('*.mat','Load Settings'); if isequal(file,0), return; end
        S = load(fullfile(path,file));
        if isfield(S,'UserSettings')
            U=S.UserSettings;
            if isfield(U,'Pre'), s.Pre=U.Pre; set(edtPre,'String',num2str(s.Pre)); end
            if isfield(U,'Post'), s.Post=U.Post; set(edtPost,'String',num2str(s.Post)); end
            if isfield(U,'BLStart'), s.BLStart=U.BLStart; set(edtBLStart,'String',num2str(s.BLStart)); end
            if isfield(U,'BLWidth'), s.BLWidth=U.BLWidth; set(edtBLWidth,'String',num2str(s.BLWidth)); end
            if isfield(U,'Bin'), s.BinMS=U.Bin; set(edtBin,'String',num2str(s.BinMS)); end
            if isfield(U,'AUCWindows'), s.AUCWindows=U.AUCWindows; tblAUC.Data=[s.AUCWindows nan(6,2)]; end
            if isfield(U,'Prefix'), s.Prefix=U.Prefix; set(edtPrefix,'String',s.Prefix); end
            if isfield(U,'LastDir'), s.LastDir=U.LastDir; end
            if isfield(U,'CropHeadS'), s.CropHeadS=U.CropHeadS; set(edtCropHead,'String',num2str(s.CropHeadS)); end
            if isfield(U,'CropTailS'), s.CropTailS=U.CropTailS; set(edtCropTail,'String',num2str(s.CropTailS)); end
        else
            warndlg('Selected MAT file has no UserSettings struct.','Load Settings');
        end
    end

%% ── Helpers ──
    function refreshEventLists
        if isempty(s.MasterArray)
            strs = {'(upload data first)'};
        else
            s.EventNames = unique(cellstr(string(s.MasterArray(:,1))));
            strs = s.EventNames;
        end
        set(lbExportEv,'String',strs,'Value',min(1,numel(strs)));
        set(lbTicks,'String',strs,'Value',min(1,numel(strs)));
        set(lbPethEv,'String',strs,'Value',min(1,numel(strs)));
        s.TickSelections = strs; % default: all
    end

    function [F490, F405, Yfit, dff, z] = prepDeltaF
        F490 = smoothdata(s.Ch490,'lowess',max(3,round(0.002*s.Fs)));
        F405 = smoothdata(s.Ch405,'lowess',max(3,round(0.002*s.Fs)));
        b = polyfit(F405(:), F490(:), 1);
        Yfit = b(1).*F405 + b(2);
        dff  = (F490 - Yfit) ./ Yfit;
        z    = zscore(dff);
    end

    function [t, zAvg, dffAvg, trialZ, trialD] = computePETH(eventName, pre, post, blStart, blWidth, binMS)
        [~, ~, ~, dff, z] = prepDeltaF();
        rows = strcmp(string(s.MasterArray(:,1)), string(eventName));
        onsets = cellfun(@double, s.MasterArray(rows,2)); onsets = onsets(:);
        bins = round(binMS * 1e-3 * s.Fs); wnd = round(([pre post] .* s.Fs)); tIdx = -wnd(1):bins:wnd(2); t = (tIdx(:))/s.Fs;
        nTr = numel(onsets); trialZ=nan(numel(t),nTr); trialD=nan(numel(t),nTr);
        blSamp = sort(round([-blStart  -(blStart - blWidth)] * s.Fs));
        for i = 1:nTr
            t0 = onsets(i); idx0 = findClosestIndex(s.Ts, t0); winIdx = (idx0-wnd(1)):(idx0+wnd(2));
            if winIdx(1) < 1 || winIdx(end) > numel(s.Ts), continue; end
            segZ = z(winIdx); segD = dff(winIdx);
            blIdx = (idx0 + blSamp(1)):(idx0 + blSamp(2)); blIdx(blIdx<1 | blIdx>numel(z)) = [];
            if numel(blIdx)<5, continue; end
            muZ = mean(z(blIdx),'omitnan'); sdZ = std(z(blIdx),[],'omitnan'); muD = mean(dff(blIdx),'omitnan');
            segZ = (segZ - muZ) ./ max(sdZ,eps); segD = (segD - muD);
            B  = buffer(segZ, bins); B  = B(:,1:(floor(numel(segZ)/bins)));  trialZ(1:size(B,2),i)  = mean(B,1,'omitnan')';
            Bd = buffer(segD, bins); Bd = Bd(:,1:(floor(numel(segD)/bins))); trialD(1:size(Bd,2),i) = mean(Bd,1,'omitnan')';
        end
        L = size(trialZ,1); t = t(1:L);
        zAvg   = mean(trialZ, 2, 'omitnan');
        dffAvg = mean(trialD, 2, 'omitnan');
    end

    function out = prefixEv(ev)
        if isempty(s.Prefix), out = sanitize(ev);
        else, out = [sanitize(s.Prefix) '_' sanitize(ev)];
        end
    end

    function FastPrint(base)
        figsDir = fullfile(s.LastDir,'Figures'); if ~exist(figsDir,'dir'), mkdir(figsDir); end
        if isempty(base), base = 'Figure'; end
        if ~isempty(s.Prefix), base = [sanitize(s.Prefix) '_' base]; end
        fn = makeUnique(figsDir, [base '.png']);
        set(gcf,'PaperPositionMode','auto'); print(gcf, fn, '-dpng','-r200');
    end

    function str = sanitize(str), str = regexprep(string(str), '[^\w\-]+', '_'); str = char(str); end
    function idx = findClosestIndex(x, val), [~, idx] = min(abs(x - val)); end
    function name = makeUnique(dirPath, fileName)
        if ~exist(dirPath,'dir'), mkdir(dirPath); end
        [~,b,ext] = fileparts(fileName); name = fullfile(dirPath, [b ext]); k = 1;
        while exist(name,'file'), name = fullfile(dirPath, sprintf('%s_%d%s', b, k, ext)); k = k + 1; end
    end
    function toggleAll(lb)
        strs = get(lb,'String'); if ischar(strs), strs = cellstr(strs); end
        if isempty(strs) || strcmp(strs{1},'(upload data first)'), return; end
        if numel(get(lb,'Value')) < numel(strs), set(lb,'Value',1:numel(strs)); else, set(lb,'Value',1); end
    end

%% ── TDT helpers ──
    function sOut = chooseAndReadStreams(sIn, data, startBuf, endBuf)
        sOut = sIn;
        if ~isfield(data,'streams') || isempty(fieldnames(data.streams))
            error('pmat:NoStreams','No streams found in this TDT block.');
        end
        streams = data.streams; names = fieldnames(streams);

        candSig = names(contains(lower(names),{'490','465','470','560','sig'})); if isempty(candSig), candSig = names; end
        candIso = names(contains(lower(names),{'405','iso','control'}));       if isempty(candIso), candIso = names; end

        [iSig,ok1] = listdlg('PromptString','Select SIGNAL stream (e.g. 490/470/465):', ...
                              'SelectionMode','single','ListString',candSig,'ListSize',[300 300]);
        if ~ok1, error('pmat:Cancelled','User cancelled.'); end
        [iIso,ok2] = listdlg('PromptString','Select CONTROL/ISOBESTIC stream (e.g. 405):', ...
                             'SelectionMode','single','ListString',candIso,'ListSize',[300 300]);
        if ~ok2, error('pmat:Cancelled','User cancelled.'); end
        sigName = candSig{iSig}; isoName = candIso{iIso};

        sig = streams.(sigName); iso = streams.(isoName);
        if ~isfield(sig,'data') || ~isfield(iso,'data'), error('pmat:Empty','Selected streams have no data'); end

        n = min(numel(sig.data), numel(iso.data));
        sigV = sig.data(1:n); isoV = iso.data(1:n);
        fs   = sig.fs; if isempty(fs) || ~isfinite(fs), fs = iso.fs; end

        sOut.Fs = fs; t = (0:n-1)'/fs;
        startIdx = min(n, 1+startBuf); endIdx = max(1, n-endBuf);

        sOut.Ts    = t(startIdx:endIdx);
        sOut.Ch490 = sigV(startIdx:endIdx);
        sOut.Ch405 = isoV(startIdx:endIdx);

        cm = lines(4); sOut.ColorMap(sigName) = cm(1,:); sOut.ColorMap(isoName) = cm(2,:);
    end

    function [MA, EN] = buildEventsFromEpocs(data, defaultDur)
        MA = {}; EN = {};
        if ~isfield(data,'epocs') || isempty(fieldnames(data.epocs)), return; end
        eNames = fieldnames(data.epocs);
        for i = 1:numel(eNames)
            nm = eNames{i}; E = data.epocs.(nm);
            if ~isfield(E,'onset') || isempty(E.onset), continue; end
            on = E.onset(:);
            if isfield(E,'offset') && ~isempty(E.offset)
                off = E.offset(:); m = min(numel(on), numel(off));
                on  = on(1:m); off = off(1:m);
            else
                off = on + defaultDur;
            end
            for k = 1:numel(on), MA(end+1,:) = {nm, on(k), off(k)}; end %#ok<AGROW>
            EN{end+1} = nm; %#ok<AGROW>
        end
        EN = unique(EN);
    end

%% ── Events CSV helpers (tolerant) ──
    function v = stripBOM(v0)
        bom = char(65279); c = cellstr(string(v0)); c = regexprep(c, ['^' bom], '');
        v = string(c);
    end
    function idx = findFirstMatch(vnames, keys)
        vnames = string(vnames); keys = lower(string(keys));
        [tf,~] = ismember(vnames, keys); idx = find(tf,1,'first');
        if isempty(idx)
            for k = 1:numel(keys)
                m = find(contains(vnames, keys(k)), 1, 'first'); if ~isempty(m), idx = m; return, end
            end
        end
    end
    function out = smartNum(col)
        if iscell(col) || isstring(col), out = smartStr2double(string(col));
        elseif isdatetime(col)
            dt = col; m = ~isnat(dt); out = nan(size(dt));
            if any(m), dt0 = min(dt(m)); out(m) = seconds(dt(m)-dt0); end
        else, out = double(col);
        end
    end
    function out = smartStr2double(ss)
        ss = string(ss); out = nan(size(ss));
        for i = 1:numel(ss)
            t = strtrim(ss(i)); if t=="" || strcmpi(t,'nan'), out(i)=NaN; continue; end
            t = regexprep(t,'^"(.*)"$','$1'); if contains(t,',') && ~contains(t,'.'), t = strrep(t,',','.'); end
            x = str2double(t); if ~isnan(x), out(i)=x; continue; end
        end
        if any(isnan(out))
            try
                dt = datetime(ss,'InputFormat',''); m  = ~isnat(dt) & isnan(out);
                if any(m), dt0 = min(dt(m)); out(m) = seconds(dt(m)-dt0); end
            catch, end
        end
    end
    function [ev,on,off] = readEventsLoose(ff, defaultDur)
        raw = fileread(ff); raw = strrep(raw, sprintf('\r'), ''); 
        lines = regexp(raw, '\n', 'split'); lines = lines(~cellfun(@isempty,lines));
        if isempty(lines), error('pmat:EmptyFile','Empty events file.'); end
        L1 = lines{1}; delims = {',',';','\t'}; counts = cellfun(@(d) numel(strfind(L1,d)), delims);
        [~,di] = max(counts); delim = delims{di};
        toks = cellfun(@(ln) splitLine(ln,delim), lines, 'uni',0);
        first = toks{1}; isHdr = any(~cellfun(@isNumericLike, first)); data = toks(1+isHdr:end);
        if isempty(data), error('pmat:NoData','No event data rows.'); end
        maxc = max(cellfun(@numel,data)); for i=1:numel(data), data{i}(end+1:maxc) = {''}; end
        M = vertcat(data{:});
        nonnum = ~cellfun(@isNumericLike, M); [~,eIdx] = max(sum(nonnum,1));
        numMask = cellfun(@isNumericLike, M); numCounts = sum(numMask,1); numCols = find(numCounts >= 0.6*size(M,1)); if isempty(numCols), numCols = find(numCounts>0); end
        if isempty(numCols), error('pmat:NoNumeric','No numeric time columns.'); end
        onCol = numCols(1); offCol = []; if numel(numCols)>=2, offCol=numCols(2); end
        ev  = cellstr(strtrim(string(M(:,eIdx))));
        on  = smartStr2double(string(M(:,onCol)));
        if isempty(offCol), off = on + defaultDur;
        else, off = smartStr2double(string(M(:,offCol))); bad = isnan(off); off(bad) = on(bad) + defaultDur;
        end
    end
    function parts = splitLine(ln,delim)
        parts = strsplit(ln, delim, 'CollapseDelimiters', false);
        parts = strtrim(parts); parts = regexprep(parts,'^"(.*)"$','$1');
        if ~isempty(parts), parts{1} = regexprep(parts{1}, sprintf('^\xEF\xBB\xBF'), ''); end
    end
    function tf = isNumericLike(tok)
        t = strtrim(string(tok)); if t=="", tf=false; return; end
        t = regexprep(t,'^"(.*)"$','$1'); if contains(t,',') && ~contains(t,'.'), t = strrep(t,',','.'); end
        tf = ~isnan(str2double(t));
    end
end
