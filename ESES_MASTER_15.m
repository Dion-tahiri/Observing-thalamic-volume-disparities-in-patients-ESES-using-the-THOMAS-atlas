%% ============================================================
%% ESES MASTER ANALYSIS SCRIPT
%% Single script — run from top to bottom
%% Requires: swtest.m in MATLAB path
%% File needed (both Part 1 and Part 2 use this single file):
%%   /Users/diontahiri/Desktop/ESES+ContrVOLS.xlsx
%% ============================================================

%% Clear everything from previous runs
close all; clear; clc
fprintf('Starting ESES Master Analysis...\n\n')

%% ============================================================
%% COLOUR PALETTE — purple primary, baby blue for clear contrast
%% ============================================================
% Purples (use wherever a single colour or a control/ESES pair is needed)
PUR_LILAC = [0.72 0.60 0.85];   % light lilac  (e.g. Control fills)
PUR_MED   = [0.55 0.42 0.72];   % medium purple (e.g. ESES fills)
PUR_DK    = [0.36 0.22 0.52];   % deep purple  (lines, medians, text)
PUR_DEEP  = [0.30 0.18 0.45];   % deepest purple
% Baby blue — only when a CLEAR distinction from purple is required
BABY_BLUE = [0.45 0.72 0.92];
% Threshold-line colours (kept distinct for readability)
THR_RED   = [0.80 0.20 0.30];   % large / Bonferroni
THR_BLUE  = BABY_BLUE;          % medium / -1.96 SD
THR_GREEN = [0.30 0.65 0.45];   % small / uncorrected
% Effect-size tier colours (purple ramp + blue for top tier)
TIER_TOP  = PUR_DEEP;           % exceptionally large
TIER_VLG  = PUR_DK;             % very large
TIER_LRG  = PUR_MED;            % large
TIER_MED  = BABY_BLUE;          % medium

%% ============================================================
%% HISTOGRAM RESOLUTION — tune here, applies to every histogram
%% ============================================================
% HIST_NBINS raises the X resolution (more, narrower bins). At these sample
% sizes bins alone cannot produce a bell: any bin count fine enough to be
% "high resolution" puts 0-1 subjects in most bins, which reads as a comb
% rather than a curve. The smooth kernel-density curve overlaid on top is
% what actually shows the distribution shape; the bins show the raw data
% underneath it. Raise HIST_SMOOTH for a rounder, smoother curve, lower it
% to let the curve track the bins more closely.
HIST_NBINS  = 18;    % bins across the data range (was ~6-8 on MATLAB auto)
HIST_SMOOTH = 1.0;   % kernel bandwidth multiplier (1.0 = Silverman default)
HIST_RES    = 400;   % export DPI for histogram figures

%% ============================================================
%% SETUP — Create folder structure
%% ============================================================
base_dir = '/Users/diontahiri/Desktop/figures';
p1_dir   = fullfile(base_dir, 'Part1_TotalThalamus');
summ_dir = fullfile(base_dir, 'Summary');

for d = {base_dir, p1_dir, summ_dir}
    if ~exist(d{1}, 'dir'); mkdir(d{1}); end
end
fprintf('Figures folder ready: %s\n\n', base_dir)

%% ============================================================
%% PART 1 — TOTAL THALAMIC VOLUME ANALYSIS
%% Using ESESVOLS.xlsx (Total_THALAMUS = L + R)
%% ============================================================

fprintf('============================================================\n')
fprintf('PART 1 — TOTAL THALAMIC VOLUME\n')
fprintf('============================================================\n\n')

%% 1.1 — Load Data (from ESESVOLS — same file used in Part 2)
ctrl = readtable('/Users/diontahiri/Desktop/ESES+ContrVOLS.xlsx', 'Sheet', 'control');
eses = readtable('/Users/diontahiri/Desktop/ESES+ContrVOLS.xlsx', 'Sheet', 'ESES');

% Compute total thalamic volume as L + R (the Total_ column in the file is zeros)
ctrl.Tthal = ctrl.L_THALAMUS + ctrl.R_THALAMUS;
eses.Tthal = eses.L_THALAMUS + eses.R_THALAMUS;

%% 1.2 — Extract & Harmonise Columns
ctrl_clean = ctrl(:, {'Age', 'Sex', 'Tthal'});
eses_clean = eses(:, {'Age', 'Sex', 'Tthal'});
ctrl_clean.Properties.VariableNames{'Sex'} = 'gender';
eses_clean.Properties.VariableNames{'Sex'} = 'gender';

%% 1.3 — Add Group Labels & Combine
ctrl_clean.Group = repmat(categorical({'Control'}), height(ctrl_clean), 1);
eses_clean.Group = repmat(categorical({'ESES'}),    height(eses_clean), 1);
T = vertcat(ctrl_clean, eses_clean);

%% 1.4 — Clean & Recode
disp(sum(ismissing(T)))
T = rmmissing(T);
T.Gender = categorical(T.gender, [0 1], {'Male', 'Female'});
T.Volume = double(T.Tthal);
T.Age    = double(T.Age);
fprintf('N Control: %d\n', sum(T.Group == 'Control'))
fprintf('N ESES:    %d\n', sum(T.Group == 'ESES'))
head(T)

%% 1.5 — Figure 1: Box Plot
f = figure; boxplot(T.Volume, T.Group)
xlabel('Group'); ylabel('Thalamic Volume (mm^3)')
title('Thalamic Volume: ESES vs Control')
exportgraphics(f, fullfile(p1_dir,'Figure1_BoxPlot.png'), 'Resolution',300)
fprintf('Figure 1 saved\n')

%% 1.6 — Figure 2: Histogram
f = figure('Position',[100 100 760 520]);
histoPair(T.Volume(T.Group=='Control'), T.Volume(T.Group=='ESES'), ...
          PUR_LILAC, PUR_MED, 'Control', 'ESES', HIST_NBINS, HIST_SMOOTH);
legend('Location','best'); xlabel('Thalamic Volume (mm^3)')
title('Volume Distribution by Group')
exportgraphics(f, fullfile(p1_dir,'Figure2_Histogram.png'), 'Resolution',HIST_RES)
fprintf('Figure 2 saved\n')

%% 1.7 — Normality (Shapiro-Wilk on raw data)
ctrl_vol = T.Volume(T.Group == 'Control');
eses_vol = T.Volume(T.Group == 'ESES');
[h_c, p_c, W_c] = swtest(ctrl_vol);
[h_e, p_e, W_e] = swtest(eses_vol);
fprintf('\n--- Normality (Shapiro-Wilk) ---\n')
fprintf('Control: W=%.4f p=%.4f', W_c, p_c)
if h_c==0; fprintf(' — normal\n'); else; fprintf(' — NOT normal\n'); end
fprintf('ESES:    W=%.4f p=%.4f', W_e, p_e)
if h_e==0; fprintf(' — normal\n'); else; fprintf(' — NOT normal\n'); end

%% 1.8 — Covariate Balance
fprintf('\n--- Covariate Balance ---\n')
[~, p_age] = ttest2(T.Age(T.Group=='Control'), T.Age(T.Group=='ESES'));
fprintf('Age balance p = %.4f\n', p_age)
[~, p_gen] = fishertest(crosstab(T.Group, T.Gender));
fprintf('Gender balance p = %.4f\n', p_gen)

%% 1.9 — ANCOVA
fprintf('\n--- ANCOVA ---\n')
mdl = fitlm(T, 'Volume ~ Group + Age + Gender');
disp(mdl)
disp(anova(mdl, 'summary'))   % disp: was printing as an unlabelled "ans ="

%% 1.10 — Test Residual Normality (the correct ANCOVA assumption check)
fprintf('\n--- Residual Normality (Shapiro-Wilk) ---\n')
[h_resid, p_resid, W_resid] = swtest(mdl.Residuals.Raw(~isnan(mdl.Residuals.Raw)));
fprintf('Residuals: W=%.4f p=%.4f', W_resid, p_resid)
if h_resid==0
    fprintf(' — normal, ANCOVA valid\n')
else
    fprintf(' — NOT normal, running non-parametric fallback\n')
    cov_mdl    = fitlm(T, 'Volume ~ Age + Gender');
    adj_resids = cov_mdl.Residuals.Raw;
    [p_mw, ~, stats_mw] = ranksum(adj_resids(T.Group=='Control'), ...
                                    adj_resids(T.Group=='ESES'));
    n1 = sum(T.Group=='Control'); n2 = sum(T.Group=='ESES');
    U  = stats_mw.ranksum - n1*(n1+1)/2;
    r_rb = abs(1 - (2*U)/(n1*n2));
    fprintf('Adjusted Mann-Whitney: p=%.4f, rank-biserial r=%.4f\n', p_mw, r_rb)
end

%% 1.11 — Figures 3, 4, 5: Diagnostics
f = figure; plotResiduals(mdl,'fitted'); title('Residuals vs Fitted')
exportgraphics(f, fullfile(p1_dir,'Figure3_ResidualsVsFitted.png'),'Resolution',300)
fprintf('Figure 3 saved\n')

f = figure; plotResiduals(mdl,'probability'); title('Q-Q Plot of Residuals')
exportgraphics(f, fullfile(p1_dir,'Figure4_QQPlot.png'),'Resolution',300)
fprintf('Figure 4 saved\n')

f = figure; pLev1 = vartestn(T.Volume, T.Group, 'TestType','LeveneAbsolute');
fprintf('Levene''s test (equal variance across groups): p=%.4g\n', pLev1);
% Heteroscedasticity-robust sensitivity check on the group effect.
% Levene is typically significant here (patients ~2x as variable), so this
% re-tests Group_ESES with Huber-White HC3 SEs that don't assume equal
% variance. Beta is identical; only SE/t/p change.
[seR,tR,pR,bR] = robustCoefSE(mdl, 'Group_ESES');
clFdx = find(strcmp(mdl.CoefficientNames,'Group_ESES'),1);
fprintf(['Robust (HC3) check on Group_ESES: beta=%.1f | classical p=%.3g | ' ...
         'robust p=%.3g\n'], bR, mdl.Coefficients.pValue(clFdx), pR);
if pR < 0.05
    fprintf('  -> group effect survives heteroscedasticity-robust SEs.\n');
end
exportgraphics(gcf, fullfile(p1_dir,'Figure5_LevenesTest.png'),'Resolution',300)
close(gcf)
fprintf('Figure 5 saved\n')

%% 1.12 — Adjusted Group Means
mean_age = mean(T.Age);
adj_c = predict(mdl, table(categorical({'Control'}), mean_age, categorical({'Male'}), 'VariableNames',{'Group','Age','Gender'}));
adj_e = predict(mdl, table(categorical({'ESES'}),    mean_age, categorical({'Male'}), 'VariableNames',{'Group','Age','Gender'}));
fprintf('\n--- Adjusted Group Means ---\n')
fprintf('Control: %.2f | ESES: %.2f | Difference: %.2f\n', adj_c, adj_e, adj_c-adj_e)

%% 1.13 — Cohen's d
clean_r  = mdl.Residuals.Raw(~isnan(mdl.Residuals.Raw));
cohens_d = (adj_c - adj_e) / std(clean_r);
fprintf('Cohens d = %.4f\n', cohens_d)
% Snapshot for the Part 3 comparison figure (plain script vars can be
% overwritten by later loops; these two are needed much later).
cohens_d_p1 = cohens_d;

%% 1.14 — Figure 6: Scatter Volume vs Age by Group
f = figure;
ci = T.Group=='Control'; ei = T.Group=='ESES';
scatter(T.Age(ci),T.Volume(ci),60,'filled','MarkerFaceColor',PUR_MED,'MarkerFaceAlpha',0.6,'DisplayName','Control')
hold on
scatter(T.Age(ei),T.Volume(ei),60,'filled','MarkerFaceColor',BABY_BLUE,'MarkerFaceAlpha',0.6,'DisplayName','ESES')
pc = polyfit(T.Age(ci),T.Volume(ci),1); pe = polyfit(T.Age(ei),T.Volume(ei),1);
xc = linspace(min(T.Age(ci)),max(T.Age(ci)),100);
xe = linspace(min(T.Age(ei)),max(T.Age(ei)),100);
plot(xc,polyval(pc,xc),'-','Color',PUR_DK,'LineWidth',2,'DisplayName','Control trend')
plot(xe,polyval(pe,xe),'-','Color',BABY_BLUE*0.7,'LineWidth',2,'DisplayName','ESES trend')
rc = corr(T.Age(ci),T.Volume(ci)); re = corr(T.Age(ei),T.Volume(ei));
text(min(T.Age(ci))+0.3,max(T.Volume(ci))-300,sprintf('r_{ctrl}=%.3f',rc),'Color',PUR_DK,'FontSize',11)
text(min(T.Age(ei))+0.3,max(T.Volume(ei))-300,sprintf('r_{ESES}=%.3f',re),'Color',BABY_BLUE*0.7,'FontSize',11)
xlabel('Age (years)'); ylabel('Thalamic Volume (mm^3)')
title('GLM — Thalamic Volume vs Age by Group')
legend('Location','best'); grid on
exportgraphics(f, fullfile(p1_dir,'Figure6_ScatterAge.png'),'Resolution',300)
fprintf('Figure 6 saved\n')

%% 1.15 — GLM with Interactions & Model Comparison
glm_m = fitglm(T,'Volume ~ Group + Age + Gender','Distribution','normal','Link','identity');
glm_i = fitglm(T,'Volume ~ Group + Age + Gender + Group:Age + Group:Gender','Distribution','normal','Link','identity');
fprintf('\n--- GLM Model Comparison ---\n')
fprintf('Main AIC: %.2f | Interaction AIC: %.2f\n', glm_m.ModelCriterion.AIC, glm_i.ModelCriterion.AIC)
fprintf('Main BIC: %.2f | Interaction BIC: %.2f\n', glm_m.ModelCriterion.BIC, glm_i.ModelCriterion.BIC)
n=glm_m.NumObservations; p1=glm_m.NumCoefficients; p2=glm_i.NumCoefficients;
F_stat = ((glm_m.Deviance-glm_i.Deviance)/(p2-p1))/(glm_i.Deviance/(n-p2));
p_ftest = 1-fcdf(F_stat,p2-p1,n-p2);
fprintf('F-test p = %.4f\n', p_ftest)

%% 1.16 — Figure 7: Box Plot by Group and Gender
f = figure;
boxplot(T.Volume, strcat(cellstr(char(T.Group)),{' - '},cellstr(char(T.Gender))))
xlabel('Group & Gender'); ylabel('Thalamic Volume (mm^3)')
title('Thalamic Volume by Group and Gender'); xtickangle(45)
exportgraphics(f, fullfile(p1_dir,'Figure7_BoxPlotGroupGender.png'),'Resolution',300)
fprintf('Figure 7 saved\n')

%% 1.17 — Figure 8: Scatter by Group and Gender with Lines of Best Fit
ctrl_m = T.Group=='Control' & T.Gender=='Male';
ctrl_f = T.Group=='Control' & T.Gender=='Female';
eses_m = T.Group=='ESES'    & T.Gender=='Male';
eses_f = T.Group=='ESES'    & T.Gender=='Female';
f = figure;
scatter(T.Age(ctrl_m),T.Volume(ctrl_m),70,'filled','MarkerFaceColor',PUR_MED,'MarkerFaceAlpha',0.8,'DisplayName','Control Male')
hold on
scatter(T.Age(ctrl_f),T.Volume(ctrl_f),70,'^','MarkerEdgeColor',PUR_DK,'MarkerFaceColor',PUR_LILAC,'MarkerFaceAlpha',0.8,'DisplayName','Control Female')
scatter(T.Age(eses_m),T.Volume(eses_m),70,'filled','MarkerFaceColor',BABY_BLUE*0.75,'MarkerFaceAlpha',0.8,'DisplayName','ESES Male')
scatter(T.Age(eses_f),T.Volume(eses_f),70,'^','MarkerEdgeColor',BABY_BLUE*0.6,'MarkerFaceColor',BABY_BLUE,'MarkerFaceAlpha',0.8,'DisplayName','ESES Female')
p_cm=polyfit(T.Age(ctrl_m),T.Volume(ctrl_m),1); p_cf=polyfit(T.Age(ctrl_f),T.Volume(ctrl_f),1);
p_em=polyfit(T.Age(eses_m),T.Volume(eses_m),1); p_ef=polyfit(T.Age(eses_f),T.Volume(eses_f),1);
plot(linspace(min(T.Age(ctrl_m)),max(T.Age(ctrl_m)),100), polyval(p_cm,linspace(min(T.Age(ctrl_m)),max(T.Age(ctrl_m)),100)),'-','Color',PUR_MED,'LineWidth',2.5,'DisplayName','Control Male fit')
plot(linspace(min(T.Age(ctrl_f)),max(T.Age(ctrl_f)),100), polyval(p_cf,linspace(min(T.Age(ctrl_f)),max(T.Age(ctrl_f)),100)),'--','Color',PUR_DK,'LineWidth',2.5,'DisplayName','Control Female fit')
plot(linspace(min(T.Age(eses_m)),max(T.Age(eses_m)),100), polyval(p_em,linspace(min(T.Age(eses_m)),max(T.Age(eses_m)),100)),'-','Color',BABY_BLUE*0.75,'LineWidth',2.5,'DisplayName','ESES Male fit')
plot(linspace(min(T.Age(eses_f)),max(T.Age(eses_f)),100), polyval(p_ef,linspace(min(T.Age(eses_f)),max(T.Age(eses_f)),100)),'--','Color',BABY_BLUE*0.6,'LineWidth',2.5,'DisplayName','ESES Female fit')
r_cm=corr(T.Age(ctrl_m),T.Volume(ctrl_m)); r_cf=corr(T.Age(ctrl_f),T.Volume(ctrl_f));
r_em=corr(T.Age(eses_m),T.Volume(eses_m)); r_ef=corr(T.Age(eses_f),T.Volume(eses_f));
fprintf('\nCorrelations:\nControl Male: r=%.3f | Control Female: r=%.3f\nESES Male: r=%.3f | ESES Female: r=%.3f\n',r_cm,r_cf,r_em,r_ef)
xlabel('Age (years)'); ylabel('Thalamic Volume (mm^3)')
title('Thalamic Volume vs Age by Group and Gender (lines of best fit)')
legend('Location','eastoutside'); grid on
exportgraphics(f, fullfile(p1_dir,'Figure8_ScatterGroupGender.png'),'Resolution',300)
fprintf('Figure 8 saved\n')

%% 1.18 — Gender GLM with Interaction
glm_gend = fitglm(T,'Volume ~ Group + Age + Gender + Group:Gender','Distribution','normal','Link','identity');
fprintf('\n--- Gender GLM ---\n')
disp(glm_gend.Coefficients)
mean_age = mean(T.Age);
fprintf('Adjusted Means by Group and Gender:\n')
for grp = {'Control','ESES'}
    for gen = {'Male','Female'}
        v = predict(glm_gend, table(categorical(grp),mean_age,categorical(gen),'VariableNames',{'Group','Age','Gender'}));
        fprintf('%s %s: %.2f\n', grp{1}, gen{1}, v)
    end
end

%% 1.19 — Gender Comparison
fprintf('\n--- Gender Comparison ---\n')
m_vol = T.Volume(T.Gender=='Male');   f_vol = T.Volume(T.Gender=='Female');
cm_v  = T.Volume(ctrl_m);            cf_v  = T.Volume(ctrl_f);
em_v  = T.Volume(eses_m);            ef_v  = T.Volume(eses_f);
[~,p_ov]  = ttest2(m_vol, f_vol);
[~,p_cg]  = ttest2(cm_v,  cf_v);
[~,p_eg]  = ttest2(em_v,  ef_v);
fprintf('Overall:  Male=%.1f (SD=%.1f) vs Female=%.1f (SD=%.1f), p=%.4f\n', mean(m_vol),std(m_vol),mean(f_vol),std(f_vol),p_ov)
fprintf('Control:  Male=%.1f (SD=%.1f) vs Female=%.1f (SD=%.1f), p=%.4f\n', mean(cm_v),std(cm_v),mean(cf_v),std(cf_v),p_cg)
fprintf('ESES:     Male=%.1f (SD=%.1f) vs Female=%.1f (SD=%.1f), p=%.4f\n', mean(em_v),std(em_v),mean(ef_v),std(ef_v),p_eg)
d_ov = (mean(m_vol)-mean(f_vol))/sqrt((std(m_vol)^2+std(f_vol)^2)/2);
d_cg = (mean(cm_v)-mean(cf_v))/sqrt((std(cm_v)^2+std(cf_v)^2)/2);
d_eg = (mean(em_v)-mean(ef_v))/sqrt((std(em_v)^2+std(ef_v)^2)/2);
fprintf('Cohens d — Overall: %.4f | Control: %.4f | ESES: %.4f\n', d_ov, d_cg, d_eg)

%% 1.20 — Figure 9: Box Plot by Gender and Group
f = figure;
boxplot(T.Volume, strcat(cellstr(char(T.Gender)),{' - '},cellstr(char(T.Group))))
xlabel('Gender & Group'); ylabel('Thalamic Volume (mm^3)')
title('Thalamic Volume by Gender and Group'); xtickangle(45)
exportgraphics(f, fullfile(p1_dir,'Figure9_BoxPlotGenderGroup.png'),'Resolution',300)
fprintf('Figure 9 saved\n')

%% 1.21 — Figure 10: Histograms Male vs Female
f = figure('Position',[100 100 1180 520]);
subplot(1,2,1)
histoPair(cm_v, cf_v, PUR_MED, BABY_BLUE, 'Male', 'Female', HIST_NBINS, HIST_SMOOTH);
legend('Location','best'); xlabel('Thalamic Volume (mm^3)'); title('Control — Male vs Female')
subplot(1,2,2)
histoPair(em_v, ef_v, PUR_MED, BABY_BLUE, 'Male', 'Female', HIST_NBINS, HIST_SMOOTH);
legend('Location','best'); xlabel('Thalamic Volume (mm^3)'); title('ESES — Male vs Female')
exportgraphics(f, fullfile(p1_dir,'Figure10_HistogramMaleFemale.png'),'Resolution',HIST_RES)
fprintf('Figure 10 saved\n')

%% 1.21a — Figure 10b: Histograms Control vs ESES
%% Mirror of Figure 10, but the two overlaid distributions are the GROUPS
%% (Control vs ESES) instead of the sexes. Left panel pools both sexes; the
%% two right panels split by sex so any sex-specific separation is visible.
%% Same colours/bins/smoothing as Figure 10 for direct visual comparison.
f = figure('Position',[100 100 1500 480]);
subplot(1,3,1)
histoPair(ctrl_vol, eses_vol, PUR_MED, BABY_BLUE, 'Control', 'ESES', HIST_NBINS, HIST_SMOOTH);
legend('Location','best'); xlabel('Thalamic Volume (mm^3)'); title('All — Control vs ESES')
subplot(1,3,2)
histoPair(cm_v, em_v, PUR_MED, BABY_BLUE, 'Control', 'ESES', HIST_NBINS, HIST_SMOOTH);
legend('Location','best'); xlabel('Thalamic Volume (mm^3)'); title('Male — Control vs ESES')
subplot(1,3,3)
histoPair(cf_v, ef_v, PUR_MED, BABY_BLUE, 'Control', 'ESES', HIST_NBINS, HIST_SMOOTH);
legend('Location','best'); xlabel('Thalamic Volume (mm^3)'); title('Female — Control vs ESES')
exportgraphics(f, fullfile(p1_dir,'Figure10b_HistogramControlESES.png'),'Resolution',HIST_RES)
fprintf('Figure 10b saved\n')

%% 1.21b — Violin Plots (raw + age/gender-adjusted), purple scheme
%% Custom violins via kernel density (works on ANY MATLAB version).
%% Adjusted volume = residual from an Age+Gender model + overall mean
%% (removes age & gender, keeps the group difference and the volume scale).
adj_mdl    = fitlm(T, 'Volume ~ Age + Gender');   % model WITHOUT group
T.VolAdj   = adj_mdl.Residuals.Raw + mean(T.Volume);

% ordered group x gender category (Male before Female within each group)
gg     = strcat(cellstr(char(T.Group)),{' - '},cellstr(char(T.Gender)));
gg_ord = {'Control - Male','Control - Female','ESES - Male','ESES - Female'};
gg_cat = categorical(gg, gg_ord, 'Ordinal', true);

cols2 = {PUR_MED, PUR_DK};
cols4 = {PUR_LILAC, PUR_MED, PUR_DK, PUR_DEEP};

violinSpecs = { ...
  'Volume', {'Control','ESES'}, T.Group, cols2, 'Thalamic Volume (mm^3)',          'Raw Thalamic Volume by Group',                  'Violin_Raw_Groups.png'; ...
  'VolAdj', {'Control','ESES'}, T.Group, cols2, 'Adjusted Thalamic Volume (mm^3)', 'Age/Gender-Adjusted Volume by Group',           'Violin_Adjusted_Groups.png'; ...
  'Volume', gg_ord,             gg_cat,  cols4, 'Thalamic Volume (mm^3)',          'Raw Thalamic Volume by Group and Gender',       'Violin_Raw_GroupGender.png'; ...
  'VolAdj', gg_ord,             gg_cat,  cols4, 'Adjusted Thalamic Volume (mm^3)', 'Age/Gender-Adjusted Volume by Group and Gender','Violin_Adjusted_GroupGender.png'};

for k = 1:size(violinSpecs,1)
    yvar   = violinSpecs{k,1};
    cats   = violinSpecs{k,2};
    grpvec = violinSpecs{k,3};
    cc     = violinSpecs{k,4};
    ydata  = T.(yvar);

    fv = figure('Color','w','Position',[100 100 900 680]); hold on
    for j = 1:numel(cats)
        d = ydata(grpvec == cats{j});
        d = d(~isnan(d));
        topCol = cc{min(j,numel(cc))};             % darker top colour for this group
        botCol = topCol + (1 - topCol)*0.55;       % lighter bottom (fades toward white)
        drawViolin(d, j, topCol, botCol);          % gradient violin (function at end)
    end
    set(gca,'XTick',1:numel(cats),'XTickLabel',strrep(cats,' - ','\newline'));
    xlim([0.4 numel(cats)+0.6]);
    ylabel(violinSpecs{k,5},'FontSize',15,'Color',PUR_DK,'FontWeight','bold')
    title(violinSpecs{k,6},'FontSize',16,'Color',PUR_DK,'FontWeight','bold')
    ax = gca; ax.FontSize=13; ax.XColor=PUR_DK; ax.YColor=PUR_DK; ax.LineWidth=1.2; ax.Box='off';
    grid on; ax.GridColor=PUR_MED; ax.GridAlpha=0.12;
    exportgraphics(fv, fullfile(p1_dir, violinSpecs{k,7}), 'Resolution', 300);
end
fprintf('Violin plots saved (raw + adjusted, groups + group/gender)\n')

%% 1.22 — Z-scores
ctrl_model = fitglm(T(T.Group=='Control',:),'Volume ~ Age + Gender','Distribution','normal','Link','identity');
eses_tbl   = T(T.Group=='ESES',:);
eses_pred  = predict(ctrl_model, eses_tbl);
eses_resid = eses_tbl.Volume - eses_pred;
[~,mu,sig] = zscore(ctrl_model.Residuals.Raw);
eses_z     = (eses_resid - mu) / sig;
fprintf('\n--- Normative Z-scores ---\n')
fprintf('Mean=%.4f | SD=%.4f | Min=%.4f | Max=%.4f\n', mean(eses_z),std(eses_z),min(eses_z),max(eses_z))
zmean_p1 = mean(eses_z);   % snapshot for the Part 3 comparison figure
fprintf('Patients below -1.96: %d / %d (%.1f%%)\n', sum(eses_z<-1.96),length(eses_z),100*sum(eses_z<-1.96)/length(eses_z))

f = figure('Position',[100 100 760 520]);
histoSingle(eses_z, PUR_MED, 'ESES patients', HIST_NBINS, HIST_SMOOTH, true);
xline(0,'k--','LineWidth',1.5,'DisplayName','Control mean')
xline(-1.96,'--','Color',THR_BLUE,'LineWidth',1.5,'DisplayName','-1.96 SD')
xline(-2,'--','Color',THR_GREEN,'LineWidth',1.5,'DisplayName','-2 SD')
xlabel('Z-score')
title('Normative Z-scores: ESES Thalamic Volume vs Control Model')
legend('Location','best'); grid on
exportgraphics(f, fullfile(p1_dir,'Figure11_ZScoreHistogram.png'),'Resolution',HIST_RES)
fprintf('Figure 11 saved\n')

f = figure;
bar(sort(eses_z),'FaceColor',PUR_MED,'FaceAlpha',0.75)
yline(0,'k--','LineWidth',1.5)
yline(-1.96,'--','Color',THR_BLUE,'LineWidth',1.5,'DisplayName','-1.96 SD')
yline(-2,'--','Color',THR_GREEN,'LineWidth',1.5,'DisplayName','-2 SD')
xlabel('ESES Patient (sorted by severity)'); ylabel('Z-score')
title('Individual ESES Patient Z-scores (sorted)'); grid on
exportgraphics(f, fullfile(p1_dir,'Figure12_ZScoreIndividual.png'),'Resolution',300)
fprintf('Figure 12 saved\n')

fprintf('\n--- Individual ESES Patient Z-scores ---\n')
for i = 1:length(eses_z)
    fprintf('Patient %2d: Age=%.1f, Gender=%s, Z=%.3f\n', i, eses_tbl.Age(i), char(eses_tbl.Gender(i)), eses_z(i))
end

fprintf('\nAll Part 1 figures saved to: %s\n\n', p1_dir)

%% ============================================================
%% PART 2 — INDIVIDUAL THALAMIC NUCLEI ANALYSIS
%% Using ESESVOLS.xlsx
%% Adaptive testing: ANCOVA if residuals normal, Mann-Whitney if not
%% ============================================================

fprintf('============================================================\n')
fprintf('PART 2 — INDIVIDUAL THALAMIC NUCLEI\n')
fprintf('============================================================\n\n')

%% 2.1 — Load Data
ctrl2 = readtable('/Users/diontahiri/Desktop/ESES+ContrVOLS.xlsx', 'Sheet', 'control');
eses2 = readtable('/Users/diontahiri/Desktop/ESES+ContrVOLS.xlsx', 'Sheet', 'ESES');

%% 2.2 — Auto-detect nuclei from columns BEFORE column AN
%% Excel column AN = the 40th column. We take every nucleus whose L_/R_
%% columns both appear before AN, and we EXCLUDE 'MTT' here because it
%% gets its own separate analysis later (even though it sits past AN).
AN_COL = 40;   % Excel 'AN' is the 40th column (A=1 ... Z=26, AA=27 ... AN=40)

vn = ctrl2.Properties.VariableNames;
cutoff = min(AN_COL-1, numel(vn));         % last column index to consider (before AN)
preAN  = vn(1:cutoff);

% Structures excluded from the study by design. Anything listed here is
% dropped at detection, so it never enters ANY part: not Part 2's nucleus
% family or its Bonferroni divisor, not the selectivity mixed model, not
% Part 3, not the Part 4B asymmetry family, and not any figure or Excel.
%   MTT — not a thalamic nucleus (mammillothalamic tract)
%   Hb  — habenula: removed from the study
EXCLUDE_NUCLEI = {'MTT','Hb'};

% nucleus base names that have BOTH L_ and R_ before AN
detected = {};
for i = 1:numel(preAN)
    tok = regexp(preAN{i}, '^L_(.+)$', 'tokens', 'once');
    if ~isempty(tok)
        base = tok{1};
        if ismember(['R_' base], preAN) && ~any(strcmpi(base, EXCLUDE_NUCLEI))
            detected{end+1} = base; %#ok<SAGROW>
        end
    end
end
detected = unique(detected, 'stable');
fprintf('Excluded by design: %s\n', strjoin(EXCLUDE_NUCLEI, ', '));
fprintf('Auto-detected %d structures before column AN:\n', numel(detected));
fprintf('  %s\n', strjoin(detected, ', '));

% compute Total_ = L + R for each detected nucleus, on both sheets
for i = 1:numel(detected)
    L=['L_' detected{i}]; R=['R_' detected{i}]; Tot=['Total_' detected{i}];
    if ismember(L,ctrl2.Properties.VariableNames) && ismember(R,ctrl2.Properties.VariableNames)
        ctrl2.(Tot) = ctrl2.(L) + ctrl2.(R);
    end
    if ismember(L,eses2.Properties.VariableNames) && ismember(R,eses2.Properties.VariableNames)
        eses2.(Tot) = eses2.(L) + eses2.(R);
    end
end
if ismember('Total_THALAMUS', ctrl2.Properties.VariableNames)
    fprintf('Verification — Total_THALAMUS first 5 control values:\n')
    disp(ctrl2.Total_THALAMUS(1:5))
end

%% 2.3 — Define Variables & Bonferroni Threshold
common_vars = strcat('Total_', detected);   % ALL structures, incl. whole thalamus
nVars      = length(common_vars);           % used by Parts 3 and 5-8

% Part 2 runs on the NUCLEI ONLY. The whole thalamus is excluded here for
% two reasons:
%   1. It is already analysed in full in Part 1 (Tthal = L+R THALAMUS), so
%      running it again here duplicates that analysis.
%   2. It is the SUM of these same nuclei, so counting it as one of the
%      tests spends a Bonferroni slot on a composite of the other tests
%      and shrinks the threshold for every nucleus.
% It is therefore treated as a separate primary measure (Part 1) rather
% than as one of the exploratory nucleus-level tests corrected for here.
nuc_vars = common_vars(~strcmp(common_vars, 'Total_THALAMUS'));
nNuc     = numel(nuc_vars);
if nNuc == nVars
    fprintf('NOTE: no Total_THALAMUS column found — Part 2 family unchanged.\n')
end
% Each PART corrects over the number of comparisons IT makes. The threshold
% is therefore named per part — a single shared 'alpha_bonf' silently gave
% Part 3 (which tests 1 more structure) Part 2's threshold.
alpha_bonf2 = 0.05 / nNuc;                  % PART 2 family: nuclei only
fprintf('Part 2 family: %d nuclei (whole thalamus excluded — see Part 1)\n', nNuc)
fprintf('Part 2 Bonferroni threshold = %.6f (0.05 / %d)\n\n', alpha_bonf2, nNuc)

%% 2.4 — Create nucleus subfolders
for v = 1:nNuc
    d = fullfile(base_dir, nuc_vars{v});
    if ~exist(d,'dir'); mkdir(d); end
end
fprintf('Nucleus subfolders created\n\n')

%% 2.5 — Initialise Results Table
results = table('Size',[nNuc 21], ...
    'VariableTypes',{'string','double','double','double','double', ...
                     'double','double','double','double','double', ...
                     'double','double','double','string','string','string','double', ...
                     'double','double','double','double'}, ...
    'VariableNames',{'Variable', ...
                     'Control_Mean','Control_SD','ESES_Mean','ESES_SD', ...
                     'Adj_Mean_Control','Adj_Mean_ESES', ...
                     'Beta','pValue','pValue_Bonf_Sig', ...
                     'CohensD','Z_mean','Z_pct_abnormal', ...
                     'Normality_Control','Normality_ESES', ...
                     'Test_Used','Age_Effect_p', ...
                     'pValue_FDR','pValue_FDR_Sig','pLevene','pRobust'});

%% 2.6 — Main Analysis Loop  (nuclei only — whole thalamus is Part 1)
% Storage for the combined all-nuclei scatter grid built after this loop.
scat_name = cell(nNuc,1);
scat_cAge = cell(nNuc,1);  scat_cVol = cell(nNuc,1);
scat_eAge = cell(nNuc,1);  scat_eVol = cell(nNuc,1);
for v = 1:nNuc
    varname = nuc_vars{v};
    fprintf('\n############################################################\n')
    fprintf('## NUCLEUS: %s\n', varname)
    fprintf('############################################################\n')

    % Build combined table
    cb = table(ctrl2.Age, ctrl2.Sex, ctrl2.(varname), 'VariableNames',{'Age','gender','Volume'});
    eb = table(eses2.Age, eses2.Sex, eses2.(varname), 'VariableNames',{'Age','gender','Volume'});
    cb.Group = repmat(categorical({'Control'}),height(cb),1);
    eb.Group = repmat(categorical({'ESES'}),   height(eb),1);
    T2 = vertcat(cb, eb);
    T2.Gender = categorical(T2.gender,[0 1],{'Male','Female'});
    T2.Age    = double(T2.Age);
    T2.Volume = double(T2.Volume);
    T2 = rmmissing(T2);
    nuc_dir = fullfile(base_dir, varname);

    cv = T2.Volume(T2.Group=='Control');
    ev = T2.Volume(T2.Group=='ESES');
    fprintf('N Control: %d | N ESES: %d\n', sum(T2.Group=='Control'), sum(T2.Group=='ESES'))

    % Raw normality
    fprintf('\n--- Raw Data Normality (Shapiro-Wilk) ---\n')
    [h_c,p_c,W_c] = swtest(cv); [h_e,p_e,W_e] = swtest(ev);
    fprintf('Control: W=%.4f p=%.4f', W_c,p_c); if h_c==0; fprintf(' — normal\n'); else; fprintf(' — NOT normal\n'); end
    fprintf('ESES:    W=%.4f p=%.4f', W_e,p_e); if h_e==0; fprintf(' — normal\n'); else; fprintf(' — NOT normal\n'); end

    % Covariate balance (note: same subjects each time, values will repeat)
    fprintf('\n--- Covariate Balance ---\n')
    [~,p_a2] = ttest2(T2.Age(T2.Group=='Control'),T2.Age(T2.Group=='ESES'));
    [~,p_g2] = fishertest(crosstab(T2.Group,T2.Gender));
    fprintf('Age balance p=%.4f | Gender balance p=%.4f\n', p_a2, p_g2)
    fprintf('(Note: age and gender effects on THIS nucleus volume shown in ANCOVA below)\n')

    % Figure 1 — Box Plot
    fn1 = figure('Name',['BoxPlot — ' varname]);
    boxplot(T2.Volume,T2.Group); xlabel('Group'); ylabel('Volume (mm^3)')
    title(['Volume: ESES vs Control — ' varname])
    exportgraphics(fn1,fullfile(nuc_dir,'1_BoxPlot.png'),'Resolution',300)

    % Figure 2 — Histogram
    fn2 = figure('Name',['Histogram — ' varname],'Position',[100 100 760 520]);
    histoPair(cv, ev, PUR_LILAC, PUR_MED, 'Control', 'ESES', HIST_NBINS, HIST_SMOOTH);
    legend('Location','best'); xlabel('Volume (mm^3)')
    title(['Distribution — ' varname])
    exportgraphics(fn2,fullfile(nuc_dir,'2_Histogram.png'),'Resolution',HIST_RES)

    try
        % ANCOVA
        fprintf('\n--- ANCOVA (controlling for Age and Gender) ---\n')
        mdl2 = fitlm(T2, 'Volume ~ Group + Age + Gender');
        disp(mdl2.Coefficients)
        disp(anova(mdl2,'summary'))   % disp: was printing as an unlabelled "ans ="

        % Key age and gender effects for this nucleus
        coef = mdl2.Coefficients;
        age_p = coef.pValue(contains(mdl2.CoefficientNames,'Age'));
        gen_p = coef.pValue(contains(mdl2.CoefficientNames,'Gender'));
        fprintf('Age effect on %s: p=%.4f ', varname, age_p)
        if age_p < 0.05; fprintf('— SIGNIFICANT\n'); else; fprintf('— not significant\n'); end
        fprintf('Gender effect on %s: p=%.4f ', varname, gen_p)
        if gen_p < 0.05; fprintf('— SIGNIFICANT\n'); else; fprintf('— not significant\n'); end

        % Test residual normality — the correct ANCOVA assumption
        fprintf('\n--- Residual Normality (correct ANCOVA check) ---\n')
        raw_r = mdl2.Residuals.Raw(~isnan(mdl2.Residuals.Raw));
        [h_r,p_r,W_r] = swtest(raw_r);
        fprintf('Residuals: W=%.4f p=%.4f', W_r,p_r)

        if h_r == 0
            fprintf(' — normal, ANCOVA valid\n')
            test_used = 'ANCOVA';

            % Adjusted means
            ma2 = mean(T2.Age);
            ac2 = predict(mdl2,table(categorical({'Control'}),ma2,categorical({'Male'}),'VariableNames',{'Group','Age','Gender'}));
            ae2 = predict(mdl2,table(categorical({'ESES'}),   ma2,categorical({'Male'}),'VariableNames',{'Group','Age','Gender'}));
            fprintf('Adjusted means — Control: %.2f | ESES: %.2f | Diff (ESES-Control): %.2f\n', ac2,ae2,ae2-ac2)

            % Cohen's d
            psd2 = std(raw_r);
            d2   = (ac2-ae2)/psd2;
            fprintf('Cohens d = %.4f\n', d2)

            % Group p-value
            grp_idx = find(contains(mdl2.CoefficientNames,'ESES'));
            beta2   = mdl2.Coefficients.Estimate(grp_idx);
            p_grp2  = mdl2.Coefficients.pValue(grp_idx);

        else
            fprintf(' — NOT normal, using adjusted Mann-Whitney\n')
            test_used = 'Mann-Whitney';

            % Non-parametric: residualise covariates first
            cov_m2    = fitlm(T2,'Volume ~ Age + Gender');
            adj_r2    = cov_m2.Residuals.Raw;
            [p_grp2,~,smw] = ranksum(adj_r2(T2.Group=='Control'), adj_r2(T2.Group=='ESES'));
            n1=sum(T2.Group=='Control'); n2=sum(T2.Group=='ESES');
            U2   = smw.ranksum - n1*(n1+1)/2;
            d2   = abs(1-(2*U2)/(n1*n2)); % rank-biserial r used as effect size
            fprintf('Mann-Whitney p=%.4f, rank-biserial r=%.4f\n', p_grp2, d2)

            % ---- ADJUSTED estimates still come from the ANCOVA model -------
            % The rank test supplies the p-value because the residuals failed
            % normality. But non-normal residuals invalidate the ANCOVA's
            % INFERENCE (its t-based p), not its POINT ESTIMATE: OLS
            % coefficients are unbiased without any normality assumption.
            % So mdl2 remains the best estimate of the age/sex-adjusted group
            % difference and is used here.
            %
            % This previously used raw group means, which silently dropped the
            % age/sex adjustment for exactly the nuclei that most need it. For
            % Pul — the one nucleus with a strong age effect (~-42 mm^3/yr)
            % while the groups differ sharply in age — the raw difference
            % understated the reduction by roughly 37% (-355 vs -563 mm^3).
            ma2 = mean(T2.Age);
            ac2 = predict(mdl2,table(categorical({'Control'}),ma2,categorical({'Male'}),'VariableNames',{'Group','Age','Gender'}));
            ae2 = predict(mdl2,table(categorical({'ESES'}),   ma2,categorical({'Male'}),'VariableNames',{'Group','Age','Gender'}));
            grp_idx = find(contains(mdl2.CoefficientNames,'ESES'));
            beta2 = mdl2.Coefficients.Estimate(grp_idx);   % adjusted, ESES - Control
            fprintf('Adjusted means (from ANCOVA model) — Control: %.2f | ESES: %.2f | Diff (ESES-Control): %.2f\n', ...
                    ac2, ae2, beta2)
            fprintf('  (p above is the rank test; Beta/Adj means are model-based)\n')
        end

        % Bonferroni
        p_bonf = p_grp2 < alpha_bonf2;
        fprintf('Bonferroni: p=%.6f threshold=%.6f — ', p_grp2, alpha_bonf2)
        if p_bonf; fprintf('SIGNIFICANT\n'); else; fprintf('NOT significant\n'); end

        % GLM Interaction test
        fprintf('\n--- GLM Interaction Test ---\n')
        gm2 = fitglm(T2,'Volume ~ Group + Age + Gender','Distribution','normal','Link','identity');
        gi2 = fitglm(T2,'Volume ~ Group + Age + Gender + Group:Age + Group:Gender','Distribution','normal','Link','identity');
        n2i=gm2.NumObservations; p1i=gm2.NumCoefficients; p2i=gi2.NumCoefficients;
        F2i=((gm2.Deviance-gi2.Deviance)/(p2i-p1i))/(gi2.Deviance/(n2i-p2i));
        pF2=1-fcdf(F2i,p2i-p1i,n2i-p2i);
        fprintf('AIC: Main=%.2f Interaction=%.2f | F-test p=%.4f', gm2.ModelCriterion.AIC,gi2.ModelCriterion.AIC,pF2)
        if pF2>0.05; fprintf(' — main effects preferred\n'); else; fprintf(' — interactions significant\n'); end

        % Figures 3 & 4 — Residual diagnostics
        fn3=figure('Name',['Residuals — ' varname]);
        plotResiduals(mdl2,'fitted'); title(['Residuals vs Fitted — ' varname])
        exportgraphics(fn3,fullfile(nuc_dir,'3_ResidualsVsFitted.png'),'Resolution',300)

        fn4=figure('Name',['QQ — ' varname]);
        plotResiduals(mdl2,'probability'); title(['Q-Q Plot — ' varname])
        exportgraphics(fn4,fullfile(nuc_dir,'4_QQPlot.png'),'Resolution',300)

        % Figure 5 — Levene's test for equal variance.
        % Capture the p-value: unsuppressed, vartestn echoed it as a bare
        % "ans = 1.4889e-04" with no label.
        pLev = vartestn(T2.Volume,T2.Group,'TestType','LeveneAbsolute');
        fprintf('Levene''s test (equal variance across groups): p=%.4g\n', pLev);
        exportgraphics(gcf,fullfile(nuc_dir,'5_LevenesTest.png'),'Resolution',300)
        close(gcf)

        % Heteroscedasticity-robust (HC3) sensitivity check on Group_ESES.
        % Stored per nucleus so the summary can show classical vs robust p.
        [~,~,pRob2,~] = robustCoefSE(mdl2, 'Group_ESES');
        results.pLevene(v)   = pLev;
        results.pRobust(v)   = pRob2;
        fprintf('Robust (HC3) check on Group_ESES: classical p=%.3g | robust p=%.3g\n', ...
                mdl2.Coefficients.pValue(strcmp(mdl2.CoefficientNames,'Group_ESES')), pRob2);

        % Figure 6 — Scatter with trend lines
        fn6=figure('Name',['Scatter — ' varname]);
        ci2=T2.Group=='Control'; ei2=T2.Group=='ESES';
        % Capture the plotted data so the same scatters can be redrawn as one
        % tiled overview figure after the loop (see "ALL-NUCLEI SCATTER GRID").
        scat_name{v}   = varname;
        scat_cAge{v}   = T2.Age(ci2);   scat_cVol{v} = T2.Volume(ci2);
        scat_eAge{v}   = T2.Age(ei2);   scat_eVol{v} = T2.Volume(ei2);
        scatter(T2.Age(ci2),T2.Volume(ci2),60,'filled','MarkerFaceColor',PUR_MED,'MarkerFaceAlpha',0.6,'DisplayName','Control')
        hold on
        scatter(T2.Age(ei2),T2.Volume(ei2),60,'filled','MarkerFaceColor',BABY_BLUE,'MarkerFaceAlpha',0.6,'DisplayName','ESES')
        pc2=polyfit(T2.Age(ci2),T2.Volume(ci2),1); pe2=polyfit(T2.Age(ei2),T2.Volume(ei2),1);
        xc2=linspace(min(T2.Age(ci2)),max(T2.Age(ci2)),100);
        xe2=linspace(min(T2.Age(ei2)),max(T2.Age(ei2)),100);
        plot(xc2,polyval(pc2,xc2),'-','Color',PUR_DK,'LineWidth',2,'DisplayName','Control trend')
        plot(xe2,polyval(pe2,xe2),'-','Color',BABY_BLUE*0.7,'LineWidth',2,'DisplayName','ESES trend')
        rc2=corr(T2.Age(ci2),T2.Volume(ci2)); re2=corr(T2.Age(ei2),T2.Volume(ei2));
        text(min(T2.Age(ci2))+0.2,max(T2.Volume(ci2))*0.98,sprintf('r_{ctrl}=%.3f',rc2),'Color',PUR_DK,'FontSize',10)
        text(min(T2.Age(ei2))+0.2,max(T2.Volume(ei2))*0.98,sprintf('r_{ESES}=%.3f',re2),'Color',BABY_BLUE*0.7,'FontSize',10)
        xlabel('Age (years)'); ylabel('Volume (mm^3)')
        title(['Volume vs Age — ' varname]); legend('Location','best'); grid on
        exportgraphics(fn6,fullfile(nuc_dir,'6_ScatterAge.png'),'Resolution',300)

        % Z-scores
        fprintf('\n--- Normative Z-scores ---\n')
        cm2=fitglm(T2(T2.Group=='Control',:),'Volume ~ Age + Gender','Distribution','normal','Link','identity');
        et2=T2(T2.Group=='ESES',:);
        ez2=(et2.Volume-predict(cm2,et2));
        [~,mu2,sig2]=zscore(cm2.Residuals.Raw);
        ez2=(ez2-mu2)/sig2;
        zm2=mean(ez2); pa2=100*sum(ez2<-1.96)/length(ez2);
        fprintf('Mean Z=%.4f | SD=%.4f | Min=%.4f | Max=%.4f\n',zm2,std(ez2),min(ez2),max(ez2))
        fprintf('Abnormal (<-1.96): %d/%d (%.1f%%)\n',sum(ez2<-1.96),length(ez2),pa2)

        fn7=figure('Name',['Z-scores — ' varname],'Position',[100 100 760 520]);
        histoSingle(ez2, PUR_MED, 'ESES patients', HIST_NBINS, HIST_SMOOTH, true);
        xline(0,'k--','LineWidth',1.5,'DisplayName','Control mean')
        xline(-1.96,'--','Color',THR_BLUE,'LineWidth',1.5,'DisplayName','-1.96 SD')
        xlabel('Z-score')
        title(['Z-scores — ' varname]); legend('Location','best'); grid on
        exportgraphics(fn7,fullfile(nuc_dir,'7_ZScoreHistogram.png'),'Resolution',HIST_RES)

        fn8=figure('Name',['Z sorted — ' varname]);
        bar(sort(ez2),'FaceColor',PUR_MED,'FaceAlpha',0.75)
        yline(0,'k--','LineWidth',1.5); yline(-1.96,'--','Color',THR_BLUE,'LineWidth',1.5,'DisplayName','-1.96 SD')
        xlabel('ESES Patient (sorted)'); ylabel('Z-score')
        title(['Individual Z-scores — ' varname]); grid on
        exportgraphics(fn8,fullfile(nuc_dir,'8_ZScoreIndividual.png'),'Resolution',300)

        % Figure 9 — Scatter by Group AND Gender with lines of best fit
        fn9=figure('Name',['Scatter Group-Gender — ' varname]);
        cm_i = T2.Group=='Control' & T2.Gender=='Male';
        cf_i = T2.Group=='Control' & T2.Gender=='Female';
        em_i = T2.Group=='ESES'    & T2.Gender=='Male';
        ef_i = T2.Group=='ESES'    & T2.Gender=='Female';
        scatter(T2.Age(cm_i),T2.Volume(cm_i),60,'filled','MarkerFaceColor',PUR_MED,'MarkerFaceAlpha',0.8,'DisplayName','Control Male')
        hold on
        scatter(T2.Age(cf_i),T2.Volume(cf_i),60,'^','MarkerEdgeColor',PUR_DK,'MarkerFaceColor',PUR_LILAC,'MarkerFaceAlpha',0.8,'DisplayName','Control Female')
        scatter(T2.Age(em_i),T2.Volume(em_i),60,'filled','MarkerFaceColor',BABY_BLUE*0.75,'MarkerFaceAlpha',0.8,'DisplayName','ESES Male')
        scatter(T2.Age(ef_i),T2.Volume(ef_i),60,'^','MarkerEdgeColor',BABY_BLUE*0.6,'MarkerFaceColor',BABY_BLUE,'MarkerFaceAlpha',0.8,'DisplayName','ESES Female')
        % Lines of best fit (only if subgroup has enough points)
        if sum(cm_i)>1; p=polyfit(T2.Age(cm_i),T2.Volume(cm_i),1); x=linspace(min(T2.Age(cm_i)),max(T2.Age(cm_i)),100); plot(x,polyval(p,x),'-','Color',PUR_MED,'LineWidth',2,'HandleVisibility','off'); end
        if sum(cf_i)>1; p=polyfit(T2.Age(cf_i),T2.Volume(cf_i),1); x=linspace(min(T2.Age(cf_i)),max(T2.Age(cf_i)),100); plot(x,polyval(p,x),'--','Color',PUR_DK,'LineWidth',2,'HandleVisibility','off'); end
        if sum(em_i)>1; p=polyfit(T2.Age(em_i),T2.Volume(em_i),1); x=linspace(min(T2.Age(em_i)),max(T2.Age(em_i)),100); plot(x,polyval(p,x),'-','Color',BABY_BLUE*0.75,'LineWidth',2,'HandleVisibility','off'); end
        if sum(ef_i)>1; p=polyfit(T2.Age(ef_i),T2.Volume(ef_i),1); x=linspace(min(T2.Age(ef_i)),max(T2.Age(ef_i)),100); plot(x,polyval(p,x),'--','Color',BABY_BLUE*0.6,'LineWidth',2,'HandleVisibility','off'); end
        xlabel('Age (years)'); ylabel('Volume (mm^3)')
        title(['Volume vs Age by Group and Gender — ' varname])
        legend('Location','best'); grid on
        exportgraphics(fn9,fullfile(nuc_dir,'9_ScatterGroupGender.png'),'Resolution',300)

        fprintf('All figures saved to: %s\n', nuc_dir)

        % Close figures to keep MATLAB tidy
        close all

        % Store results
        results.Variable(v)         = string(varname);
        results.Control_Mean(v)     = mean(cv);
        results.Control_SD(v)       = std(cv);
        results.ESES_Mean(v)        = mean(ev);
        results.ESES_SD(v)          = std(ev);
        results.Adj_Mean_Control(v) = ac2;
        results.Adj_Mean_ESES(v)    = ae2;
        results.Beta(v)             = beta2;
        results.pValue(v)           = p_grp2;
        results.pValue_Bonf_Sig(v)  = p_bonf;
        results.CohensD(v)          = d2;
        results.Z_mean(v)           = zm2;
        results.Z_pct_abnormal(v)   = pa2;
        results.Test_Used(v)        = string(test_used);
        results.Age_Effect_p(v)     = age_p;
        if h_c==0; results.Normality_Control(v)="Normal"; else; results.Normality_Control(v)="Non-normal"; end
        if h_e==0; results.Normality_ESES(v)="Normal";    else; results.Normality_ESES(v)="Non-normal";    end

    catch ME
        fprintf('ERROR: %s\n\n', ME.message)
    end
end

%% 2.6b — Benjamini-Hochberg FDR Correction
% Bonferroni controls the chance of ANY false positive (very strict).
% FDR controls the expected PROPORTION of false positives among
% significant results (more powerful, increasingly the neuroimaging standard).
fprintf('\n============================================================\n')
fprintf('BENJAMINI-HOCHBERG FDR CORRECTION\n')
fprintf('============================================================\n')
valid = find(~ismissing(results.Variable));
pvals = results.pValue(valid);
m     = numel(pvals);
[p_sorted, order] = sort(pvals);             % ascending
% BH critical values and adjusted p-values
adj_sorted = zeros(m,1);
for i = m:-1:1
    raw = p_sorted(i) * m / i;
    if i == m
        adj_sorted(i) = min(raw,1);
    else
        adj_sorted(i) = min(adj_sorted(i+1), min(raw,1)); % enforce monotonicity
    end
end
% map back to original nucleus order
adj_p = zeros(m,1);
adj_p(order) = adj_sorted;
for k = 1:m
    v = valid(k);
    results.pValue_FDR(v)     = adj_p(k);
    results.pValue_FDR_Sig(v) = adj_p(k) < 0.05;
end
fprintf('%-18s %10s %10s %8s\n','Region','raw p','FDR p','FDR sig')
fprintf('%s\n', repmat('-',1,48))
for k = 1:m
    v = valid(k);
    if results.pValue(v)<0.001; ps='<0.001'; else; ps=sprintf('%.4f',results.pValue(v)); end
    if results.pValue_FDR(v)<0.001; pf='<0.001'; else; pf=sprintf('%.4f',results.pValue_FDR(v)); end
    if results.pValue_FDR_Sig(v)==1; fs='YES'; else; fs='NO '; end
    fprintf('%-18s %10s %10s %8s\n', results.Variable{v}, ps, pf, fs)
end
fprintf('\nFDR significant = adjusted p < 0.05\n')

%% 2.7 — Summary Table
fprintf('\n============================================================\n')
fprintf('FINAL SUMMARY TABLE\n')
fprintf('Bonferroni threshold: p < %.6f (0.05/%d nuclei)\n', alpha_bonf2, nNuc)
fprintf('============================================================\n')
fprintf('%-18s %9s %9s %8s %8s %6s %6s %9s %7s %14s\n', ...
    'Variable','Ctrl Mean','ESES Mean','Beta','p-val','Bonf*','FDR*','CohensD','%Abnorm','Test Used')
fprintf('%s\n', repmat('-',1,108))
for v = 1:nNuc
    if ismissing(results.Variable(v)); continue; end  % skip any nucleus that errored
    if results.pValue(v)<0.001; p_str='<0.001'; else; p_str=sprintf('%.4f',results.pValue(v)); end
    if results.pValue_Bonf_Sig(v)==1; b_str='YES'; else; b_str='NO '; end
    if results.pValue_FDR_Sig(v)==1; f_str='YES'; else; f_str='NO '; end
    fprintf('%-18s %9.1f %9.1f %8.1f %8s %6s %6s %9.3f %6.1f%% %14s\n', ...
        results.Variable{v},results.Control_Mean(v),results.ESES_Mean(v), ...
        results.Beta(v),p_str,b_str,f_str,results.CohensD(v), ...
        results.Z_pct_abnormal(v),results.Test_Used{v})
end
fprintf('\n* Bonferroni significant = p < %.6f (0.05/%d nuclei)\n', alpha_bonf2, nNuc)

% ---- Heteroscedasticity sensitivity summary --------------------------
% Levene tests the equal-variance assumption; the HC3 robust p re-tests the
% group effect WITHOUT that assumption. If classical and robust p lead to the
% same significance verdict, unequal variance is not driving the result.
fprintf('\n============================================================\n')
fprintf('HETEROSCEDASTICITY SENSITIVITY (Levene + HC3 robust SE)\n')
fprintf('============================================================\n')
fprintf('%-18s %10s %12s %12s %10s\n','Variable','Levene p','classical p','robust p','verdict')
fprintf('%s\n', repmat('-',1,64))
for v = 1:nNuc
    if ismissing(results.Variable(v)); continue; end
    pC = results.pValue(v); pR = results.pRobust(v); pL = results.pLevene(v);
    if isnan(pR)
        verdict = 'n/a';
    elseif (pC < alpha_bonf2) == (pR < alpha_bonf2)
        verdict = 'AGREE';
    else
        verdict = 'DIFFERS';
    end
    fprintf('%-18s %10.4g %12.4g %12.4g %10s\n', ...
        results.Variable{v}, pL, pC, pR, verdict);
end
fprintf(['\nVerdict compares classical vs robust at the Bonferroni threshold ' ...
         '(%.6f).\nLevene p < 0.05 flags unequal variance; a robust p that still ' ...
         'clears\nthreshold shows the group effect does not depend on that assumption.\n'], alpha_bonf2)

%% 2.8 — Save Results to Excel
% Deliberately NOT written here. EffectSize_r (the common-scale effect size,
% needed because CohensD holds Cohen's d for ANCOVA nuclei but rank-biserial
% r for Mann-Whitney ones) is not created until 2.10 below. Writing here left
% that column out of the spreadsheet entirely.

%% 2.9 — Summary Figures
% Common-scale effect size: Mann-Whitney nuclei use rank-biserial r directly;
% ANCOVA nuclei have Cohen's d converted to r via r = d/sqrt(d^2+4).
% This makes every nucleus comparable on one r axis.
results.EffectSize_r = zeros(nNuc,1);
for v = 1:nNuc
    if ismissing(results.Variable(v)); continue; end
    if results.Test_Used(v) == "ANCOVA"
        d = results.CohensD(v);
        results.EffectSize_r(v) = d / sqrt(d^2 + 4);   % convert d -> r
    else
        results.EffectSize_r(v) = results.CohensD(v);  % already r
    end
end

% Make the units of CohensD explicit. That column is NOT one metric: it holds
% Cohen's d where Test_Used=="ANCOVA" and rank-biserial r where it is
% "Mann-Whitney". The two are not comparable (Pul's 0.438 r is not smaller
% than AV's 1.469 d). EffectSize_r puts every structure on the r scale.
results.EffectSize_Type = strings(nNuc,1);
for v = 1:nNuc
    if ismissing(results.Variable(v)); continue; end
    if results.Test_Used(v) == "ANCOVA"
        results.EffectSize_Type(v) = "Cohens d";
    else
        results.EffectSize_Type(v) = "rank-biserial r";
    end
end

% NOW write the Excel — with EffectSize_r and EffectSize_Type included.
writetable(results, '/Users/diontahiri/Desktop/ESES_Results.xlsx')
fprintf('Results saved to Excel (incl. EffectSize_r + EffectSize_Type)\n')

% Effect size bar chart — EXCLUDING whole thalamus to avoid skewing the axis
nuc_only = find(results.Variable~="Total_THALAMUS" & ~ismissing(results.Variable));
fs1=figure('Name','Effect Size Summary');
b=bar(results.EffectSize_r(nuc_only),'FaceAlpha',0.7); b.FaceColor='flat';
for k=1:length(nuc_only)
    v=nuc_only(k);
    if results.pValue_Bonf_Sig(v)==1; b.CData(k,:)=PUR_MED;
    else; b.CData(k,:)=[0.78 0.74 0.84]; end
end
yline(0.5,'--','Color',THR_RED,'LineWidth',1.5,'DisplayName','Large (r=0.5)')
yline(0.3,'--','Color',THR_GREEN,'LineWidth',1.5,'DisplayName','Medium (r=0.3)')
set(gca,'XTick',1:length(nuc_only),'XTickLabel',results.Variable(nuc_only),'XTickLabelRotation',45)
ylabel('Effect size (rank-biserial r, common scale)'); ylim([0 1])
title('Effect Size per Nucleus, excl. whole thalamus (purple = Bonferroni significant)')
legend('Location','best'); grid on
exportgraphics(fs1,fullfile(summ_dir,'Summary_EffectSize.png'),'Resolution',300)

% % Abnormal bar chart — whole thalamus excluded (nuc_only, defined above):
% it is the SUM of these nuclei, so it does not belong on an axis that
% compares nuclei against each other. Its own values stay in the results
% table and in Part 1.
fs2=figure('Name','Percent Abnormal');
bar(results.Z_pct_abnormal(nuc_only),'FaceColor',PUR_MED,'FaceAlpha',0.75)
yline(100,'k--','LineWidth',1.5)
set(gca,'XTick',1:length(nuc_only),'XTickLabel',results.Variable(nuc_only),'XTickLabelRotation',45)
ylabel('% Patients Abnormal (Z<-1.96)')
title('Proportion of ESES Patients Abnormal per Nucleus (excl. whole thalamus)')
ylim([0 110]); grid on
exportgraphics(fs2,fullfile(summ_dir,'Summary_PercentAbnormal.png'),'Resolution',300)

% p-value plot — whole thalamus excluded for the same reason
fs3=figure('Name','P-values');
bar(-log10(results.pValue(nuc_only)),'FaceColor',PUR_MED,'FaceAlpha',0.75)
yline(-log10(alpha_bonf2),'--','Color',THR_RED,'LineWidth',2,'DisplayName',sprintf('Bonferroni p=%.5f',alpha_bonf2))
yline(-log10(0.05),'--','Color',THR_GREEN,'LineWidth',1.5,'DisplayName','Uncorrected p=0.05')
set(gca,'XTick',1:length(nuc_only),'XTickLabel',results.Variable(nuc_only),'XTickLabelRotation',45)
ylabel('-log10(p-value)'); title('Significance per Nucleus (excl. whole thalamus)')
legend('Location','best'); grid on
exportgraphics(fs3,fullfile(summ_dir,'Summary_Pvalues.png'),'Resolution',300)

%% 2.9b — ALL-NUCLEI SCATTER GRID (every nucleus's Volume-vs-Age in one figure)
% Redraws the per-nucleus scatter (the same data as each <nucleus>/6_ScatterAge.png)
% as a tiled panel so all nuclei can be compared side by side at a glance.
% Each panel keeps its own y-scale because nucleus volumes differ by two
% orders of magnitude; the x-axis (age) is shared in range for comparability.
validS = find(~cellfun(@isempty, scat_cVol));
if ~isempty(validS)
    nS   = numel(validS);
    % Pick a near-square grid, but prefer a layout that leaves no empty
    % panels if one exists within a sensible aspect ratio (e.g. 10 nuclei
    % tile as 2x5 rather than 3x4 with two blanks).
    ncol = ceil(sqrt(nS));
    nrow = ceil(nS/ncol);
    for cTry = ceil(sqrt(nS)):min(nS, ceil(sqrt(nS))+3)
        if mod(nS, cTry) == 0
            ncol = cTry; nrow = nS/cTry; break
        end
    end
    fGrid = figure('Color','w','Position',[60 60 380*ncol 300*nrow]);
    % common age range across all panels
    allAge = [];
    for k = validS(:)'
        allAge = [allAge; scat_cAge{k}(:); scat_eAge{k}(:)]; %#ok<AGROW>
    end
    xlo = min(allAge); xhi = max(allAge); pad = 0.03*(xhi-xlo);

    for k = 1:nS
        i = validS(k);
        subplot(nrow, ncol, k); hold on
        ca = scat_cAge{i}(:); cv = scat_cVol{i}(:);
        ea = scat_eAge{i}(:); ev = scat_eVol{i}(:);
        scatter(ca, cv, 22, 'filled', 'MarkerFaceColor',PUR_MED,  'MarkerFaceAlpha',0.55);
        scatter(ea, ev, 22, 'filled', 'MarkerFaceColor',BABY_BLUE,'MarkerFaceAlpha',0.65);
        % trend lines (guard against too-few points for a fit)
        if numel(ca) >= 2
            pc = polyfit(ca,cv,1); xc = linspace(min(ca),max(ca),50);
            plot(xc, polyval(pc,xc), '-', 'Color',PUR_DK, 'LineWidth',1.6);
        end
        if numel(ea) >= 2
            pe = polyfit(ea,ev,1); xe = linspace(min(ea),max(ea),50);
            plot(xe, polyval(pe,xe), '-', 'Color',BABY_BLUE*0.7, 'LineWidth',1.6);
        end
        xlim([xlo-pad xhi+pad]);
        title(strrep(scat_name{i},'Total_',''), 'Color',PUR_DK, 'FontWeight','bold', 'FontSize',10);
        ax=gca; ax.XColor=PUR_DK; ax.YColor=PUR_DK; ax.FontSize=8;
        grid on; ax.GridColor=PUR_MED; ax.GridAlpha=0.12; set(ax,'Color','w');
        % only label the outer axes to keep the grid clean
        if k > (nrow-1)*ncol; xlabel('Age (years)','FontSize',9); end
        if mod(k-1,ncol)==0;  ylabel('Volume (mm^3)','FontSize',9); end
    end
    % one shared legend, placed on the first panel
    subplot(nrow,ncol,1);
    hC = scatter(nan,nan,22,'filled','MarkerFaceColor',PUR_MED);
    hE = scatter(nan,nan,22,'filled','MarkerFaceColor',BABY_BLUE);
    legend([hC hE],{'Control','ESES'},'Location','best','FontSize',8);
    sgtitle('Volume vs Age — all nuclei (Control vs ESES, with trend lines)', ...
            'Color',PUR_DK,'FontWeight','bold');
    exportgraphics(fGrid, fullfile(summ_dir,'Summary_AllNuclei_ScatterGrid.png'),'Resolution',300);
    fprintf('All-nuclei scatter grid saved to: %s\n', summ_dir);
end

%% 2.10 — Effect Size Comparison Figures
fprintf('\n============================================================\n')
fprintf('EFFECT SIZE COMPARISON\n')
fprintf('============================================================\n')

% (EffectSize_r already computed in section 2.9 — common rank-biserial r scale)

% --- FIGURE A: Individual nuclei only (NO whole thalamus) ---
% Effect sizes shown on a COMMON rank-biserial r scale: Mann-Whitney
% nuclei use r directly; ANCOVA nuclei have Cohen's d converted to r
% via r = d/sqrt(d^2+4). This makes all nuclei directly comparable.
nuclei_only_idx = find(results.pValue_Bonf_Sig==1 & results.Variable~="Total_THALAMUS");
nuc_tbl = results(nuclei_only_idx,:);
[~,so_a] = sort(nuc_tbl.EffectSize_r,'descend');  % common r scale
nuc_sorted = nuc_tbl(so_a,:);

fprintf('\n--- Figure A: Individual Nuclei (common rank-biserial r, excl. whole thalamus) ---\n')
fprintf('%-18s %12s %10s %10s\n','Region','r (common)','Test','%Abnormal')
fprintf('%s\n',repmat('-',1,54))
for i=1:height(nuc_sorted)
    fprintf('%-18s %12.3f %10s %9.1f%%\n', nuc_sorted.Variable{i}, ...
        nuc_sorted.EffectSize_r(i), nuc_sorted.Test_Used{i}, nuc_sorted.Z_pct_abnormal(i))
end

fsA=figure('Name','Effect Size — Nuclei Only');
colA=zeros(height(nuc_sorted),3);
for i=1:height(nuc_sorted)
    r=nuc_sorted.EffectSize_r(i);
    if r>=0.5; colA(i,:)=TIER_VLG;
    elseif r>=0.3; colA(i,:)=TIER_LRG;
    else; colA(i,:)=TIER_MED; end
end
bA=bar(nuc_sorted.EffectSize_r,'FaceAlpha',0.85); bA.FaceColor='flat'; bA.CData=colA;
set(gca,'Color','w');   % guard against the flat-CData+alpha black-axes glitch
yline(0.5,'--','Color',THR_RED,'LineWidth',1.5,'DisplayName','Large (r=0.5)')
yline(0.3,'--','Color',THR_BLUE,'LineWidth',1.5,'DisplayName','Medium (r=0.3)')
yline(0.1,'--','Color',THR_GREEN,'LineWidth',1.5,'DisplayName','Small (r=0.1)')
set(gca,'XTick',1:height(nuc_sorted),'XTickLabel',nuc_sorted.Variable,'XTickLabelRotation',45)
ylabel('Effect size (rank-biserial r, common scale)'); ylim([0 1])
title('Effect Size per Nucleus — common r scale (Cohen''s d converted to r)')
legend('Location','northeast'); grid on
for i=1:height(nuc_sorted)
    text(i,nuc_sorted.EffectSize_r(i)+0.02,sprintf('%.3f',nuc_sorted.EffectSize_r(i)), ...
        'HorizontalAlignment','center','FontSize',9,'FontWeight','bold')
end
exportgraphics(fsA,fullfile(summ_dir,'Summary_EffectSize_NucleiOnly.png'),'Resolution',300)

%% 2.11 — NUCLEUS VOLUME PROFILE
%% Control vs ESES side by side for every nucleus, then a comparison of
%% the group effect BETWEEN nuclei.
%%
%% The whole thalamus is EXCLUDED from every figure in this section. It
%% is the SUM of these nuclei, so putting it on the same axis compares a
%% composite against its own parts (not independent), and its ~100x
%% larger volume flattens every nucleus into an invisible sliver.
%% Whole-thalamus results are reported in full in Part 1 and kept in the
%% main results table.
%%
%% Figures produced:
%%   1. Raw volumes, Control vs ESES side by side, all nuclei on one
%%      panel (log scale — nuclei span ~2 orders of magnitude).
%%   2. The same data split into size tiers on LINEAR axes, so real mm^3
%%      differences stay legible for the small nuclei.
%%   3. Age/gender-ADJUSTED % difference per nucleus (+95% CI). A common,
%%      scale-free axis — this is the figure on which nuclei ARE meant to
%%      be compared with each other.
%%   4. Control-referenced Z profile + a test of whether the deviation
%%      from normal DIFFERS between nuclei (selective vs uniform atrophy).
%%
%% Effect estimates here come from one common model (Volume ~ Group +
%% Age + Gender) so every nucleus is estimated identically and the % axis
%% is meaningful. SIGNIFICANCE is taken from the adaptive test already
%% run in 2.6 (ANCOVA or Mann-Whitney), so nothing here contradicts the
%% main results table.
fprintf('\n============================================================\n')
fprintf('NUCLEUS VOLUME PROFILE — CONTROL vs ESES, AND BETWEEN NUCLEI\n')
fprintf('(whole thalamus excluded — it is the sum of these nuclei)\n')
fprintf('============================================================\n')

nvKeep = find(~ismissing(results.Variable) & results.Variable~="Total_THALAMUS");
nP     = numel(nvKeep);

if nP < 2
    fprintf('Fewer than 2 usable nuclei — profile section skipped.\n');
else

nvName   = strings(nP,1);
nvCtrlN  = zeros(nP,1);  nvEsesN  = zeros(nP,1);
nvCtrlMu = nan(nP,1);    nvEsesMu = nan(nP,1);
nvAdjC   = nan(nP,1);    nvAdjE   = nan(nP,1);   nvAdjDif = nan(nP,1);
nvPct    = nan(nP,1);    nvPctLo  = nan(nP,1);   nvPctHi  = nan(nP,1);
nvPancova = nan(nP,1);   % the ANCOVA's own p — the one consistent with the CI
nvMeanZ  = nan(nP,1);    nvSemZ   = nan(nP,1);
cVols    = cell(nP,1);   eVols    = cell(nP,1);

nEsesAll = height(eses2);
Zwide    = nan(nEsesAll, nP);         % ESES subject x nucleus Z matrix

cAgeAll = double(ctrl2.Age); cSexAll = double(ctrl2.Sex);
eAgeAll = double(eses2.Age); eSexAll = double(eses2.Sex);

for i = 1:nP
    v  = nvKeep(i);
    vn = results.Variable{v};
    nvName(i) = string(vn);

    cVol = double(ctrl2.(vn));  eVol = double(eses2.(vn));
    cok  = ~isnan(cVol) & ~isnan(cAgeAll) & ~isnan(cSexAll);
    eok  = ~isnan(eVol) & ~isnan(eAgeAll) & ~isnan(eSexAll);
    if sum(cok) < 5 || sum(eok) < 5
        fprintf('%-18s skipped (n too small)\n', vn); continue
    end

    cVols{i} = cVol(cok);           eVols{i} = eVol(eok);
    nvCtrlN(i)  = sum(cok);         nvEsesN(i)  = sum(eok);
    nvCtrlMu(i) = mean(cVol(cok));  nvEsesMu(i) = mean(eVol(eok));

    % common covariate-adjusted model — identical form for every nucleus
    Tp = table([cAgeAll(cok); eAgeAll(eok)], ...
               [cSexAll(cok); eSexAll(eok)], ...
               [cVol(cok);    eVol(eok)], ...
               'VariableNames',{'Age','gender','Volume'});
    Tp.Group  = [repmat(categorical({'Control'}), sum(cok),1); ...
                 repmat(categorical({'ESES'}),    sum(eok),1)];
    Tp.Gender = categorical(Tp.gender,[0 1],{'Male','Female'});

    try
        mdlP = fitlm(Tp,'Volume ~ Group + Age + Gender');
        gi   = find(contains(mdlP.CoefficientNames,'ESES'),1);
        % p_ANCOVA is this model's OWN p for the group term. The 95% CI below
        % is derived from THIS model, so p_ANCOVA is the p that agrees with
        % it. `pValue` carried from 2.6 is the ADAPTIVE p (rank-based for
        % Pul/LGN/MGN) and is the one to report. They can disagree: MGN's CI
        % excludes zero while its adaptive p = 0.0797. Both are stored so the
        % discrepancy is visible rather than silent.
        if ~isempty(gi)
            dAdj = mdlP.Coefficients.Estimate(gi);   % ESES - Control, adjusted
            seA  = mdlP.Coefficients.SE(gi);
            tcr  = tinv(0.975, mdlP.DFE);
            mAge = mean(Tp.Age);
            % adjusted control mean at mean age, averaged over both genders
            pM = predict(mdlP, table(categorical({'Control'}), mAge, categorical({'Male'}), ...
                                     'VariableNames',{'Group','Age','Gender'}));
            pF = predict(mdlP, table(categorical({'Control'}), mAge, categorical({'Female'}), ...
                                     'VariableNames',{'Group','Age','Gender'}));
            nvAdjC(i)   = (pM + pF)/2;
            nvAdjE(i)   = nvAdjC(i) + dAdj;
            nvAdjDif(i) = dAdj;
            nvPct(i)    = 100 *  dAdj            / nvAdjC(i);
            nvPctLo(i)  = 100 * (dAdj - tcr*seA) / nvAdjC(i);
            nvPctHi(i)  = 100 * (dAdj + tcr*seA) / nvAdjC(i);
            % This model's OWN p for the group term. The CI just above comes
            % from THIS model, so p_ANCOVA is the p that is internally
            % consistent with it. `pValue` (carried from 2.6) is the ADAPTIVE
            % p and is the one to REPORT. For the three rank-tested nuclei
            % they can disagree — MGN's CI excludes zero while its adaptive
            % p = 0.0797. Storing both makes that visible instead of looking
            % like an inconsistency.
            nvPancova(i) = mdlP.Coefficients.pValue(gi);
        end
    catch ME
        fprintf('%-18s adjusted model failed: %s\n', vn, ME.message);
    end

    % control-referenced Z for each ESES patient (same formula as 2.6)
    try
        cmP = fitglm(Tp(Tp.Group=='Control',:),'Volume ~ Age + Gender', ...
                     'Distribution','normal','Link','identity');
        etP = Tp(Tp.Group=='ESES',:);
        zP  = etP.Volume - predict(cmP, etP);
        [~,muP,sgP] = zscore(cmP.Residuals.Raw);
        zP  = (zP - muP)/sgP;
        nvMeanZ(i)   = mean(zP);
        nvSemZ(i)    = std(zP)/sqrt(numel(zP));
        Zwide(eok,i) = zP;
    catch ME
        fprintf('%-18s Z model failed: %s\n', vn, ME.message);
    end
end

% keep only nuclei that produced a usable adjusted estimate
nvP = table(nvName, nvKeep, nvCtrlN, nvEsesN, nvCtrlMu, nvEsesMu, ...
            nvAdjC, nvAdjE, nvAdjDif, nvPct, nvPctLo, nvPctHi, nvPancova, nvMeanZ, nvSemZ, ...
    'VariableNames',{'Nucleus','ResRow','N_Control','N_ESES','Ctrl_Mean_mm3', ...
                     'ESES_Mean_mm3','Adj_Ctrl_mm3','Adj_ESES_mm3','AdjDiff_mm3', ...
                     'PctDiff','PctDiff_lo','PctDiff_hi','p_ANCOVA_matchesCI','Mean_Z','SEM_Z'});
nvP.CtrlVals = cVols;
nvP.EsesVals = eVols;
okP   = nvP.N_Control>0 & ~isnan(nvP.PctDiff);
nvP   = nvP(okP,:);
Zwide = Zwide(:, okP);
nP    = height(nvP);

% carry across the significance already established in 2.6 / 2.6b
nvP.pValue       = results.pValue(nvP.ResRow);
nvP.pValue_FDR   = results.pValue_FDR(nvP.ResRow);
nvP.Bonf_Sig     = results.pValue_Bonf_Sig(nvP.ResRow);
nvP.FDR_Sig      = results.pValue_FDR_Sig(nvP.ResRow);
nvP.Test_Used    = results.Test_Used(nvP.ResRow);
nvP.EffectSize_r = results.EffectSize_r(nvP.ResRow);

[~,ordSz]  = sort(nvP.Ctrl_Mean_mm3,'descend');   % size profile order
[~,ordPct] = sort(nvP.PctDiff,'ascend');          % most reduced first
[~,ordZ]   = sort(nvP.Mean_Z,'ascend');           % furthest from normal first
labSz  = strrep(cellstr(nvP.Nucleus(ordSz)), 'Total_','');
labPct = strrep(cellstr(nvP.Nucleus(ordPct)),'Total_','');
labZ   = strrep(cellstr(nvP.Nucleus(ordZ)),  'Total_','');
GREY_NS = [0.80 0.76 0.86];   % not-significant bar fill

% ---------- FIGURE 1: all nuclei, Control vs ESES side by side (log) ----------
fNV1 = figure('Color','w','Position',[80 80 max(1100, 78*nP+240) 640]);
hold on
for k = 1:nP
    i = ordSz(k);
    drawBoxAt(nvP.CtrlVals{i}, k-0.19, 0.16, PUR_LILAC, PUR_DK);
    drawBoxAt(nvP.EsesVals{i}, k+0.19, 0.16, PUR_MED,   PUR_DEEP);
    st = repmat('*', 1, double(nvP.FDR_Sig(i)==1) + double(nvP.Bonf_Sig(i)==1));
    if ~isempty(st)
        ytop = max([nvP.CtrlVals{i}; nvP.EsesVals{i}]);
        text(k, ytop*1.20, st, 'HorizontalAlignment','center', ...
             'FontSize',13,'FontWeight','bold','Color',PUR_DK);
    end
end
hC = plot(NaN,NaN,'s','MarkerSize',11,'MarkerFaceColor',PUR_LILAC,'MarkerEdgeColor',PUR_DK,  'LineStyle','none');
hE = plot(NaN,NaN,'s','MarkerSize',11,'MarkerFaceColor',PUR_MED,  'MarkerEdgeColor',PUR_DEEP,'LineStyle','none');
set(gca,'YScale','log');
yl = ylim; ylim([yl(1) yl(2)*1.8]);
set(gca,'XTick',1:nP,'XTickLabel',labSz,'XTickLabelRotation',45);
xlim([0.4 nP+0.6]);
ylabel('Volume (mm^3, log scale)','Color',PUR_DK,'FontWeight','bold');
title({'Nucleus volumes — Control vs ESES, side by side (nuclei ordered by size)', ...
       'Whole thalamus excluded: it is the sum of these nuclei.  Log scale because nuclei differ ~100-fold in size.  ** Bonferroni, * FDR'}, ...
       'Color',PUR_DK);
legend([hC hE],{'Control','ESES'},'Location','northeast');
ax=gca; ax.XColor=PUR_DK; ax.YColor=PUR_DK; grid on; ax.GridColor=PUR_MED; ax.GridAlpha=0.12;
exportgraphics(fNV1, fullfile(summ_dir,'Summary_NucleiVolumes_ControlvsESES.png'),'Resolution',300);

% ---------- FIGURE 2: same, split by size tier on linear axes ----------
nTier  = min(3, nP);
edgesT = round(linspace(0, nP, nTier+1));
tierOf = zeros(1,nP);
for t = 1:nTier; tierOf(edgesT(t)+1:edgesT(t+1)) = t; end
tierName = {'Largest nuclei','Mid-sized nuclei','Smallest nuclei'};
fNV2 = figure('Color','w','Position',[80 80 1150 320*nTier]);
for t = 1:nTier
    kk = find(tierOf==t);
    if isempty(kk); continue; end
    subplot(nTier,1,t); hold on
    for j = 1:numel(kk)
        i = ordSz(kk(j));
        drawBoxAt(nvP.CtrlVals{i}, j-0.19, 0.16, PUR_LILAC, PUR_DK);
        drawBoxAt(nvP.EsesVals{i}, j+0.19, 0.16, PUR_MED,   PUR_DEEP);
        st = repmat('*', 1, double(nvP.FDR_Sig(i)==1) + double(nvP.Bonf_Sig(i)==1));
        if ~isempty(st)
            ytop = max([nvP.CtrlVals{i}; nvP.EsesVals{i}]);
            text(j, ytop, st, 'HorizontalAlignment','center','VerticalAlignment','bottom', ...
                 'FontSize',12,'FontWeight','bold','Color',PUR_DK);
        end
    end
    yl = ylim; ylim([yl(1) yl(1)+(yl(2)-yl(1))*1.15]);
    set(gca,'XTick',1:numel(kk),'XTickLabel',labSz(kk),'XTickLabelRotation',30);
    xlim([0.4 numel(kk)+0.6]);
    ylabel('Volume (mm^3)','Color',PUR_DK,'FontWeight','bold');
    if t == 1
        hC=plot(NaN,NaN,'s','MarkerSize',10,'MarkerFaceColor',PUR_LILAC,'MarkerEdgeColor',PUR_DK,  'LineStyle','none');
        hE=plot(NaN,NaN,'s','MarkerSize',10,'MarkerFaceColor',PUR_MED,  'MarkerEdgeColor',PUR_DEEP,'LineStyle','none');
        legend([hC hE],{'Control','ESES'},'Location','northeast');
        title({'Nucleus volumes — Control vs ESES, linear scale within size tiers (whole thalamus excluded)', ...
               tierName{t}},'Color',PUR_DK);
    else
        title(tierName{min(t,3)},'Color',PUR_DK);
    end
    ax=gca; ax.XColor=PUR_DK; ax.YColor=PUR_DK; grid on; ax.GridColor=PUR_MED; ax.GridAlpha=0.12;
end
exportgraphics(fNV2, fullfile(summ_dir,'Summary_NucleiVolumes_ControlvsESES_byScale.png'),'Resolution',300);

% ---------- FIGURE 3: adjusted % difference — the BETWEEN-nuclei comparison ----------
fNV3 = figure('Color','w','Position',[80 80 max(1000, 66*nP+220) 620]);
b3 = bar(nvP.PctDiff(ordPct),'FaceAlpha',0.92); b3.FaceColor='flat';
col3 = zeros(nP,3);
for k = 1:nP
    i = ordPct(k);
    if     nvP.Bonf_Sig(i)==1; col3(k,:) = PUR_DK;
    elseif nvP.FDR_Sig(i)==1;  col3(k,:) = PUR_MED;
    else;                      col3(k,:) = GREY_NS;
    end
end
b3.CData = col3;
hold on
errorbar(1:nP, nvP.PctDiff(ordPct), ...
         nvP.PctDiff(ordPct)-nvP.PctDiff_lo(ordPct), ...
         nvP.PctDiff_hi(ordPct)-nvP.PctDiff(ordPct), ...
         'LineStyle','none','Color',PUR_DEEP,'LineWidth',1,'CapSize',4);
yline(0,'k-','LineWidth',1);
h1=plot(NaN,NaN,'s','MarkerSize',10,'MarkerFaceColor',PUR_DK, 'MarkerEdgeColor','none','LineStyle','none');
h2=plot(NaN,NaN,'s','MarkerSize',10,'MarkerFaceColor',PUR_MED,'MarkerEdgeColor','none','LineStyle','none');
h3=plot(NaN,NaN,'s','MarkerSize',10,'MarkerFaceColor',GREY_NS,'MarkerEdgeColor','none','LineStyle','none');
set(gca,'XTick',1:nP,'XTickLabel',labPct,'XTickLabelRotation',45);
xlim([0.4 nP+0.6]);
ylabel('ESES vs Control volume difference (%)','Color',PUR_DK,'FontWeight','bold');
title({'Which nuclei are proportionally most reduced in ESES? — comparison BETWEEN nuclei', ...
       'Age/gender-adjusted % difference, whiskers = 95% CI. Common % scale, so nuclei are directly comparable here. Whole thalamus excluded (composite).'}, ...
       'Color',PUR_DK);
legend([h1 h2 h3],{'Bonferroni significant','FDR significant','not significant'},'Location','best');
ax=gca; ax.XColor=PUR_DK; ax.YColor=PUR_DK; grid on; ax.GridColor=PUR_MED; ax.GridAlpha=0.12;
exportgraphics(fNV3, fullfile(summ_dir,'Summary_NucleiPctDiff.png'),'Resolution',300);

% ---------- BETWEEN-NUCLEI STATISTICS: selective or uniform atrophy? ----------
% Z is already control-standardised per nucleus, so nuclei sit on a common
% scale and CAN be compared with each other. (1|Subject) absorbs each
% patient's overall thalamic size, so the Nucleus term asks whether some
% nuclei are hit harder than others beyond a global reduction.
selF=NaN; selDF1=NaN; selDF2=NaN; selP=NaN; zLongOK=false;
subOK  = find(all(~isnan(Zwide),2));
devP   = nan(nP,1);
devFDR = nan(nP,1);
if numel(subOK) >= 5
    Zw   = Zwide(subOK,:);
    nSub = numel(subOK);
    try
        zTbl = table(categorical(repmat((1:nSub)',nP,1)), ...
                     categorical(repelem(cellstr(nvP.Nucleus), nSub, 1)), ...
                     Zw(:), 'VariableNames',{'Subject','Nucleus','Z'});
        lmeZ = fitlme(zTbl,'Z ~ Nucleus + (1|Subject)');
        aovZ = anova(lmeZ);
        ri   = find(strcmp(cellstr(aovZ.Term),'Nucleus'),1);
        if ~isempty(ri)
            selF=aovZ.FStat(ri); selDF1=aovZ.DF1(ri); selDF2=aovZ.DF2(ri); selP=aovZ.pValue(ri);
            zLongOK = true;
        end
    catch ME
        fprintf('Between-nuclei mixed model failed: %s\n', ME.message);
    end
    % post-hoc: which nuclei deviate from the patient's OWN mean Z?
    dev = Zw - mean(Zw,2);
    for i = 1:nP
        di = dev(:,i);
        try
            if swtest(di)==0; [~,devP(i)] = ttest(di); else; devP(i) = signrank(di); end
        catch
            devP(i) = NaN;
        end
    end
    okD = ~isnan(devP);
    if any(okD); devFDR(okD) = bhFDR(devP(okD)); end
else
    fprintf('Fewer than 5 ESES patients with complete data across all nuclei —\n');
    fprintf('between-nuclei selectivity test skipped.\n');
end

% ---------- FIGURE 4: Z profile + selectivity ----------
fNV4 = figure('Color','w','Position',[80 80 max(1000, 66*nP+220) 620]);
b4 = bar(nvP.Mean_Z(ordZ),'FaceAlpha',0.92); b4.FaceColor='flat';
col4 = zeros(nP,3);
for k = 1:nP
    i = ordZ(k);
    if     nvP.Bonf_Sig(i)==1; col4(k,:) = PUR_DK;
    elseif nvP.FDR_Sig(i)==1;  col4(k,:) = PUR_MED;
    else;                      col4(k,:) = GREY_NS;
    end
end
b4.CData = col4;
hold on
errorbar(1:nP, nvP.Mean_Z(ordZ), nvP.SEM_Z(ordZ), ...
         'LineStyle','none','Color',PUR_DEEP,'LineWidth',1,'CapSize',4);
hz0 = yline(0,'k-','LineWidth',1);
hz1 = yline(-1.96,'--','Color',THR_BLUE,'LineWidth',1.5);
for k = 1:nP
    i = ordZ(k);
    if ~isnan(devFDR(i)) && devFDR(i) < 0.05
        if nvP.Mean_Z(i) < 0
            yy = nvP.Mean_Z(i) - nvP.SEM_Z(i) - 0.18;
        else
            yy = nvP.Mean_Z(i) + nvP.SEM_Z(i) + 0.08;
        end
        % Literal Unicode DAGGER with Interpreter='none'. The TeX macro
        % \dagger is not in MATLAB's supported TeX subset and threw
        % "must have valid interpreter syntax" once per marker.
        text(k, yy, char(8224), 'Interpreter','none', 'HorizontalAlignment','center', ...
             'FontSize',13,'FontWeight','bold','Color',PUR_DEEP);
    end
end
yl = ylim; ylim([yl(1)-0.3 yl(2)+0.3]);
set(gca,'XTick',1:nP,'XTickLabel',labZ,'XTickLabelRotation',45);
xlim([0.4 nP+0.6]);
ylabel('Deviation from control norm (mean Z \pm SEM)','Color',PUR_DK,'FontWeight','bold');
if zLongOK
    selTxt = sprintf(['Is the atrophy selective? Nucleus effect: F(%g,%g)=%.2f, p=%s   ' ...
                      '|   %s = disproportionate vs the patient''s own mean Z (FDR<0.05)'], ...
                      selDF1, selDF2, selF, strtrim(ternaryStr(selP)), char(8224));
else
    selTxt = 'Between-nuclei selectivity test unavailable (insufficient complete data)';
end
% Interpreter 'none': selTxt carries a literal dagger character, and there is
% no other TeX in this title. (The ylabel above keeps the default interpreter
% because it needs \pm.)
title({'Distance from the control-derived normal, per nucleus (whole thalamus excluded)', selTxt}, ...
      'Color',PUR_DK, 'Interpreter','none');
legend([hz0 hz1],{'Control mean (Z=0)','Z = -1.96'},'Location','best');
ax=gca; ax.XColor=PUR_DK; ax.YColor=PUR_DK; grid on; ax.GridColor=PUR_MED; ax.GridAlpha=0.12;
exportgraphics(fNV4, fullfile(summ_dir,'Summary_NucleiZProfile.png'),'Resolution',300);

close all

% ---------- CONSOLE SUMMARY ----------
fprintf('\n--- Adjusted volume difference per nucleus (ESES vs Control) ---\n')
fprintf('Sorted by %% difference. Estimate from Volume ~ Group + Age + Gender;\n')
fprintf('p-value from the adaptive test used in 2.6.\n\n')
fprintf('%-16s %6s %6s %10s %10s %9s %19s %9s %8s\n', ...
        'Nucleus','nCtrl','nESES','Ctrl mm3','ESES mm3','Diff %','95% CI (%)','p','Mean Z');
fprintf('%s\n', repmat('-',1,100));
for k = 1:nP
    i = ordPct(k);
    fprintf('%-16s %6d %6d %10.1f %10.1f %8.1f%% %9.1f to %-7.1f %9s %8.2f\n', ...
        labPct{k}, nvP.N_Control(i), nvP.N_ESES(i), ...
        nvP.Ctrl_Mean_mm3(i), nvP.ESES_Mean_mm3(i), nvP.PctDiff(i), ...
        nvP.PctDiff_lo(i), nvP.PctDiff_hi(i), strtrim(ternaryStr(nvP.pValue(i))), nvP.Mean_Z(i));
end

fprintf('\n--- Is the atrophy SELECTIVE or UNIFORM across nuclei? ---\n')
if zLongOK
    fprintf('Mixed model  Z ~ Nucleus + (1|Subject)  on %d ESES patients x %d nuclei.\n', numel(subOK), nP);
    fprintf('Z is control-standardised per nucleus, so nuclei are on a common scale;\n');
    fprintf('the random intercept absorbs each patient''s overall thalamic size.\n');
    fprintf('Nucleus effect: F(%g,%g)=%.3f, p=%s\n', selDF1, selDF2, selF, strtrim(ternaryStr(selP)));
    if selP < 0.05
        fprintf('=> Distance from normal DIFFERS between nuclei — the atrophy looks\n');
        fprintf('   selective rather than a uniform shrinking of the whole thalamus.\n');
    else
        fprintf('=> No evidence that distance from normal differs between nuclei —\n');
        fprintf('   consistent with a uniform, global reduction. With this sample size\n');
        fprintf('   this is weak evidence of absence, not evidence of uniformity.\n');
    end
    fprintf('\nPer-nucleus deviation from the patient''s OWN mean Z (post-hoc, BH-FDR):\n');
    fprintf('%-16s %12s %10s %10s %s\n','Nucleus','mean dev','raw p','FDR p','flag');
    fprintf('%s\n', repmat('-',1,60));
    devMean = mean(Zwide(subOK,:) - mean(Zwide(subOK,:),2), 1);
    for k = 1:nP
        i = ordZ(k);
        if devFDR(i) < 0.05; fl='<-- disproportionate'; else; fl=''; end
        fprintf('%-16s %12.3f %10s %10s %s\n', labZ{k}, devMean(i), ...
            strtrim(ternaryStr(devP(i))), strtrim(ternaryStr(devFDR(i))), fl);
    end
end

% ---------- SAVE ----------
profOut = nvP(:, {'Nucleus','N_Control','N_ESES','Ctrl_Mean_mm3','ESES_Mean_mm3', ...
                  'Adj_Ctrl_mm3','Adj_ESES_mm3','AdjDiff_mm3','PctDiff','PctDiff_lo', ...
                  'PctDiff_hi','p_ANCOVA_matchesCI','Mean_Z','SEM_Z','pValue','pValue_FDR','Bonf_Sig', ...
                  'FDR_Sig','Test_Used','EffectSize_r'});
profOut.Dev_vs_ownMeanZ_p     = devP;
profOut.Dev_vs_ownMeanZ_p_FDR = devFDR;
writetable(profOut, '/Users/diontahiri/Desktop/ESES_Results_NucleiProfile.xlsx');
fprintf('\nProfile figures saved to: %s\n', summ_dir);
fprintf('Profile table saved to: /Users/diontahiri/Desktop/ESES_Results_NucleiProfile.xlsx\n');

end   % (nP >= 2)

%% ============================================================
%% PART 3 — AGE-RESTRICTED ANALYSIS (overlapping age range)
%% Re-runs the adaptive group comparison on the age band where
%% BOTH groups actually have data, for every nucleus + whole
%% thalamus.
%%
%% The band is DERIVED FROM THE DATA, not hard-coded: it is the
%% intersection of the two groups' observed age ranges (common
%% support). Outside it, one group has no one to compare against,
%% so any group difference there is carried entirely by the age
%% model rather than by matched subjects.
%% ============================================================

% --- Age band = overlap of the two groups' observed ages ------------
cAgeAll = double(ctrl2.Age); cAgeAll = cAgeAll(~isnan(cAgeAll));
eAgeAll = double(eses2.Age); eAgeAll = eAgeAll(~isnan(eAgeAll));
if isempty(cAgeAll) || isempty(eAgeAll)
    error('ESES:NoAges','Part 3: one group has no usable Age values.')
end
AGE_LO = max(min(cAgeAll), min(eAgeAll));   % inclusive
AGE_HI = min(max(cAgeAll), max(eAgeAll));   % inclusive

fprintf('\n============================================================\n')
fprintf('PART 3 — AGE-RESTRICTED ANALYSIS (overlapping ages)\n')
fprintf('============================================================\n\n')
fprintf('Age band derived from the data, not hard-coded:\n')
fprintf('  Control ages : %g – %g   (n=%d)\n', min(cAgeAll), max(cAgeAll), numel(cAgeAll))
fprintf('  ESES ages    : %g – %g   (n=%d)\n', min(eAgeAll), max(eAgeAll), numel(eAgeAll))
if AGE_HI < AGE_LO
    error('ESES:NoAgeOverlap', ...
        ['Part 3: the two groups'' age ranges do not overlap ' ...
         '(Control %g-%g vs ESES %g-%g). An age-restricted analysis ' ...
         'is not defined here.'], ...
        min(cAgeAll), max(cAgeAll), min(eAgeAll), max(eAgeAll))
end
fprintf('  OVERLAP BAND : %g – %g inclusive\n', AGE_LO, AGE_HI)
fprintf('  Dropped as outside band: %d control, %d ESES\n\n', ...
        sum(cAgeAll<AGE_LO | cAgeAll>AGE_HI), sum(eAgeAll<AGE_LO | eAgeAll>AGE_HI))
bandStr = sprintf('%g–%g', AGE_LO, AGE_HI);   % label reused in titles

% PART 3 family: every structure re-tested in this part, i.e. all nuclei AND
% the whole thalamus (Part 3 keeps the thalamus; Part 2 does not). One more
% comparison than Part 2 => a stricter threshold than Part 2's.
alpha_bonf3 = 0.05 / nVars;
fprintf('Part 3 family: %d structures (nuclei + whole thalamus)\n', nVars)
fprintf('Part 3 Bonferroni threshold = %.6f (0.05 / %d)\n\n', alpha_bonf3, nVars)

p3_dir = fullfile(base_dir, 'Part3_AgeRestricted');
if ~exist(p3_dir,'dir'); mkdir(p3_dir); end
for v = 1:nVars
    d = fullfile(p3_dir, common_vars{v});
    if ~exist(d,'dir'); mkdir(d); end
end

% Same column set as Part 2's `results`, so the age-restricted analysis can
% be read straight against the full-cohort one. Previously this table had 11
% columns to Part 2's 19 and carried no FDR at all.
results3 = table('Size',[nVars 21], ...
    'VariableTypes',[{'string'}, repmat({'double'},1,14), ...
                     {'string','string','string'}, repmat({'double'},1,3)], ...
    'VariableNames',{'Variable','N_Control','N_ESES', ...
                     'Control_Mean','Control_SD','ESES_Mean','ESES_SD', ...
                     'Adj_Mean_Control','Adj_Mean_ESES', ...
                     'Beta','pValue','pValue_Bonf_Sig','CohensD', ...
                     'Z_mean','Z_pct_abnormal', ...
                     'Normality_Control','Normality_ESES','Test_Used', ...
                     'Age_Effect_p','pValue_FDR','pValue_FDR_Sig'});

for v = 1:nVars
    varname = common_vars{v};
    fprintf('\n#### %s (age %g–%g) ####\n', varname, AGE_LO, AGE_HI);

    cb = table(ctrl2.Age, ctrl2.Sex, ctrl2.(varname), 'VariableNames',{'Age','gender','Volume'});
    eb = table(eses2.Age, eses2.Sex, eses2.(varname), 'VariableNames',{'Age','gender','Volume'});
    cb.Group = repmat(categorical({'Control'}),height(cb),1);
    eb.Group = repmat(categorical({'ESES'}),   height(eb),1);
    T3 = vertcat(cb, eb);
    T3.Gender = categorical(T3.gender,[0 1],{'Male','Female'});
    T3.Age = double(T3.Age); T3.Volume = double(T3.Volume);
    T3 = rmmissing(T3);
    % Restrict to the data-derived overlap band (inclusive)
    T3 = T3(T3.Age >= AGE_LO & T3.Age <= AGE_HI, :);

    nC = sum(T3.Group=='Control'); nE = sum(T3.Group=='ESES');
    fprintf('N Control: %d | N ESES: %d\n', nC, nE);

    % require overlap per nucleus: both groups must have a reasonable n in band
    if nC < 3 || nE < 3
        fprintf('Insufficient overlap in band — skipped.\n');
        results3.Variable(v) = string(varname);
        results3.N_Control(v) = nC; results3.N_ESES(v) = nE;
        results3.Test_Used(v) = "skipped (low n)";
        continue
    end

    cv = T3.Volume(T3.Group=='Control'); ev = T3.Volume(T3.Group=='ESES');

    % ---- THE PART 2 ENGINE ------------------------------------------
    % Identical statistics to Parts 2/5/6/7; only the grouping differs.
    % The Z reference is the IN-BAND controls, matching this part's scope.
    grp3 = double(T3.Group=='ESES');                 % 0 = Control, 1 = ESES
    sex3 = double(T3.Gender=='Female');              % 0 = Male, 1 = Female
    inC3 = (grp3==0);
    R3 = adaptiveGroupEngine(T3.Volume, T3.Age, sex3, grp3, [0 1], {'Control','ESES'}, ...
                             T3.Volume(inC3), T3.Age(inC3), sex3(inC3));
    test_used = R3.Test_Used; pg = R3.pValue; es = R3.CohensD;
    p_bonf = pg < alpha_bonf3;
    zm3 = R3.Z_mean_G2; pa3 = R3.Z_pct_abn_G2;       % G2 = ESES
    zvec3 = R3.Z_vec_G2;                             % per-patient Z, in-band ref
    fprintf('%s: effect=%.3f, p=%.4f, Bonferroni %s | mean Z=%.3f, %.1f%% below -1.96 (n=%d)\n', ...
            test_used, es, pg, string(p_bonf), zm3, pa3, numel(zvec3));

    % Scatter (group), purple scheme
    nd = fullfile(p3_dir, varname);
    fsc = figure('Color','w','Position',[100 100 800 600]);
    ci=T3.Group=='Control'; ei=T3.Group=='ESES';
    scatter(T3.Age(ci),T3.Volume(ci),60,'filled','MarkerFaceColor',PUR_MED,'MarkerFaceAlpha',0.6,'DisplayName','Control'); hold on
    scatter(T3.Age(ei),T3.Volume(ei),60,'filled','MarkerFaceColor',BABY_BLUE,'MarkerFaceAlpha',0.6,'DisplayName','ESES');
    if sum(ci)>1; pc=polyfit(T3.Age(ci),T3.Volume(ci),1); xx=linspace(AGE_LO,AGE_HI,50); plot(xx,polyval(pc,xx),'-','Color',PUR_DK,'LineWidth',2,'DisplayName','Control trend'); end
    if sum(ei)>1; pe=polyfit(T3.Age(ei),T3.Volume(ei),1); xx=linspace(AGE_LO,AGE_HI,50); plot(xx,polyval(pe,xx),'-','Color',BABY_BLUE*0.7,'LineWidth',2,'DisplayName','ESES trend'); end
    xlabel('Age (years)','Color',PUR_DK,'FontWeight','bold'); ylabel('Volume (mm^3)','Color',PUR_DK,'FontWeight','bold')
    title(['Volume vs Age (' bandStr ') — ' varname],'Color',PUR_DK,'FontWeight','bold')
    legend('Location','best'); grid on
    if AGE_HI > AGE_LO; xlim([AGE_LO AGE_HI]); end   % guard: degenerate band
    ax=gca; ax.XColor=PUR_DK; ax.YColor=PUR_DK; ax.GridColor=PUR_MED; ax.GridAlpha=0.12;
    exportgraphics(fsc, fullfile(nd,'1_ScatterAge_AgeOverlap.png'),'Resolution',300);

    % Box plot (group) in band, purple
    fbx = figure('Color','w','Position',[100 100 600 600]);
    boxplot(T3.Volume, T3.Group,'Colors',PUR_DK);
    hb=findobj(gca,'Tag','Box'); cset={PUR_LILAC,PUR_MED};
    for j=1:numel(hb); patch(get(hb(j),'XData'),get(hb(j),'YData'),cset{j},'FaceAlpha',0.7,'EdgeColor',PUR_DK); end
    ylabel('Volume (mm^3)','Color',PUR_DK,'FontWeight','bold')
    title(['Volume (' bandStr ') — ' varname],'Color',PUR_DK,'FontWeight','bold')
    ax=gca; ax.XColor=PUR_DK; ax.YColor=PUR_DK;
    exportgraphics(fbx, fullfile(nd,'2_BoxPlot_AgeOverlap.png'),'Resolution',300);

    % Z distribution (in-band reference) — mirrors Part 1's Z figure so the
    % age-matched normative picture is shown, not just summarised as %abnormal.
    if numel(zvec3) >= 2
        fz = figure('Color','w','Position',[100 100 800 600]);
        histogram(zvec3, 'BinWidth',0.5, 'FaceColor',PUR_MED, 'FaceAlpha',0.75, ...
                  'EdgeColor',PUR_DK); hold on
        yl = ylim;
        plot([-1.96 -1.96], yl, '--', 'Color',THR_RED, 'LineWidth',2, 'DisplayName','Z = -1.96');
        plot([0 0], yl, '-', 'Color',PUR_DK, 'LineWidth',1.2);
        xlabel('Z (vs in-band controls)','Color',PUR_DK,'FontWeight','bold')
        ylabel('Number of patients','Color',PUR_DK,'FontWeight','bold')
        title({['Age-matched Z distribution — ' varname], ...
               sprintf('mean Z=%.2f, %.0f%% below -1.96 (n=%d)', zm3, pa3, numel(zvec3))}, ...
              'Color',PUR_DK,'FontWeight','bold')
        ax=gca; ax.XColor=PUR_DK; ax.YColor=PUR_DK; ax.GridColor=PUR_MED; ax.GridAlpha=0.12; grid on
        exportgraphics(fz, fullfile(nd,'3_Zdist_AgeOverlap.png'),'Resolution',300);
    end
    close all

    results3.Variable(v)=string(varname); results3.N_Control(v)=nC; results3.N_ESES(v)=nE;
    results3.Control_Mean(v)=R3.G1_Mean; results3.Control_SD(v)=R3.G1_SD;
    results3.ESES_Mean(v)=R3.G2_Mean;    results3.ESES_SD(v)=R3.G2_SD;
    results3.Adj_Mean_Control(v)=R3.Adj_Mean_G1; results3.Adj_Mean_ESES(v)=R3.Adj_Mean_G2;
    results3.Beta(v)=R3.Beta; results3.CohensD(v)=es;
    results3.pValue(v)=pg; results3.pValue_Bonf_Sig(v)=p_bonf;
    results3.Test_Used(v)=string(test_used);
    results3.Normality_Control(v)=R3.Normality_G1; results3.Normality_ESES(v)=R3.Normality_G2;
    results3.Age_Effect_p(v)=R3.Age_Effect_p;
    results3.Z_mean(v)=zm3; results3.Z_pct_abnormal(v)=pa3;
end

% ---- BH-FDR across the structures actually tested --------------------
% Part 3 previously had Bonferroni only. FDR is added so it matches Part 2.
valid3f = find(~ismissing(results3.Variable) & ~isnan(results3.pValue));
if ~isempty(valid3f)
    results3.pValue_FDR(valid3f) = bhFDR(results3.pValue(valid3f));
    results3.pValue_FDR_Sig(valid3f) = double(results3.pValue_FDR(valid3f) < 0.05);
end

% ---- Common-scale effect size for Part 3 -----------------------------
% Like Part 2, Part 3's CohensD column holds Cohen's d for ANCOVA structures
% but rank-biserial r for Mann-Whitney ones. Converting d -> r puts every
% structure on ONE scale, which is required before Part 2 and Part 3 can be
% compared against each other (a structure can switch test between the two
% parts, so comparing the raw column would mix metrics).
results3.EffectSize_r = nan(nVars,1);
for v = 1:nVars
    if ismissing(results3.Variable(v)) || isnan(results3.CohensD(v)); continue; end
    if results3.Test_Used(v) == "ANCOVA"
        d = results3.CohensD(v);
        results3.EffectSize_r(v) = d / sqrt(d^2 + 4);   % convert d -> r
    else
        results3.EffectSize_r(v) = results3.CohensD(v); % already r
    end
end

% Part 3 summary table
fprintf('\n=== PART 3 SUMMARY (ages %g–%g, data-derived overlap) ===\n', AGE_LO, AGE_HI);
% Transparency: the threshold is set before the loop, so it corrects for all
% nVars structures. Any structure skipped for low n in the band was never
% actually tested, which makes the correction conservative by that many.
nTested3 = sum(~ismissing(results3.Variable) & results3.Test_Used~="skipped (low n)");
fprintf('Bonferroni threshold: p < %.6f (0.05/%d structures)\n', alpha_bonf3, nVars);
if nTested3 < nVars
    fprintf(['NOTE: only %d of %d structures were actually testable in this band.\n' ...
             '      The threshold still corrects for %d, so it is conservative here.\n' ...
             '      Correcting for the %d tested would give p < %.6f.\n'], ...
             nTested3, nVars, nVars, nTested3, 0.05/max(nTested3,1));
end
fprintf('%-18s %7s %7s %9s %9s %7s %8s %10s %s\n','Region','nCtrl','nESES','Effect','p-val','Bonf','meanZ','%Abnorm','Test');
fprintf('%s\n', repmat('-',1,90));
for v=1:nVars
    if ismissing(results3.Variable(v)); continue; end
    if results3.Test_Used(v)=="skipped (low n)"
        fprintf('%-18s %7d %7d   (skipped — insufficient overlap)\n', results3.Variable{v}, results3.N_Control(v), results3.N_ESES(v));
        continue
    end
    if results3.pValue(v)<0.001; ps='<0.001'; else; ps=sprintf('%.4f',results3.pValue(v)); end
    if results3.pValue_Bonf_Sig(v)==1; bs='YES'; else; bs='NO '; end
    fprintf('%-18s %7d %7d %9.3f %9s %7s %8.2f %9.1f%% %s\n', results3.Variable{v}, ...
        results3.N_Control(v),results3.N_ESES(v),results3.CohensD(v),ps,bs, ...
        results3.Z_mean(v),results3.Z_pct_abnormal(v),results3.Test_Used{v});
end
writetable(results3, '/Users/diontahiri/Desktop/ESES_Results_AgeRestricted.xlsx');

% Part 3 effect-size summary figure (nuclei, purple)
valid3 = find(~ismissing(results3.Variable) & results3.Test_Used~="skipped (low n)" & results3.Variable~="Total_THALAMUS");
if ~isempty(valid3)
    [~,o3]=sort(results3.CohensD(valid3),'descend'); idx3=valid3(o3);
    fS3=figure('Color','w','Position',[100 100 1000 600]);
    bar(results3.CohensD(idx3),'FaceColor',PUR_MED,'FaceAlpha',0.85);
    set(gca,'XTick',1:numel(idx3),'XTickLabel',results3.Variable(idx3),'XTickLabelRotation',45);
    ylabel('Effect size','Color',PUR_DK,'FontWeight','bold');
    title(['Age-Restricted (' bandStr ') Effect Sizes — Individual Nuclei'],'Color',PUR_DK,'FontWeight','bold');
    ax=gca; ax.XColor=PUR_DK; ax.YColor=PUR_DK; grid on; ax.GridColor=PUR_MED; ax.GridAlpha=0.12;
    exportgraphics(fS3, fullfile(p3_dir,'Summary_EffectSize_AgeOverlap.png'),'Resolution',300);
end

%% 3.x — FULL-COHORT vs AGE-RESTRICTED COMPARISON FIGURES
% The central question these answer: does the group difference SURVIVE, and
% does it get stronger or weaker, when patients are compared only against
% age-matched controls? Effect sizes are on the common r scale (EffectSize_r)
% so ANCOVA and Mann-Whitney structures are directly comparable, and so a
% structure that switched test between parts is still plotted fairly.
%
%   Figure 1 — whole thalamus alone (its own panel; it is the sum of the
%              nuclei and is analysed separately throughout).
%   Figure 2 — every nucleus, full vs age-restricted side by side.
%
% Part 1 has no EffectSize_r field, so the whole thalamus's full-cohort r is
% converted here from its Part 1 Cohen's d using the same r = d/sqrt(d^2+4).

% ---- match Part 3 rows to their Part 2 / Part 1 counterparts ----
cmpName = {}; cmpFull = []; cmpRestr = []; cmpZfull = []; cmpZrestr = [];
for v = 1:nVars
    if ismissing(results3.Variable(v)) || isnan(results3.EffectSize_r(v)); continue; end
    nm = string(results3.Variable(v));
    if nm == "Total_THALAMUS"; continue; end          % handled in its own figure
    j = find(results.Variable == nm, 1);              % Part 2 row
    if isempty(j) || isnan(results.EffectSize_r(j));  continue; end
    cmpName{end+1}  = strrep(char(nm),'Total_','');   %#ok<SAGROW>
    cmpFull(end+1)  = results.EffectSize_r(j);        %#ok<SAGROW>
    cmpRestr(end+1) = results3.EffectSize_r(v);       %#ok<SAGROW>
    cmpZfull(end+1) = results.Z_mean(j);              %#ok<SAGROW>
    cmpZrestr(end+1)= results3.Z_mean(v);             %#ok<SAGROW>
end

% ---- FIGURE 1: whole thalamus, full vs age-restricted ----
tIdx3 = find(results3.Variable == "Total_THALAMUS", 1);
if ~isempty(tIdx3) && ~isnan(results3.EffectSize_r(tIdx3)) ...
        && exist('cohens_d_p1','var') && exist('zmean_p1','var')
    d1 = cohens_d_p1;                                  % Part 1 whole-thalamus d
    r_full_th  = d1 / sqrt(d1^2 + 4);                  % same common r scale
    r_restr_th = results3.EffectSize_r(tIdx3);
    fT = figure('Color','w','Position',[100 100 900 480]);

    subplot(1,2,1); ax=gca; set(ax,'Color','w'); hold on
    bar(1, r_full_th,  0.55, 'FaceColor',PUR_LILAC,'EdgeColor',PUR_MED);
    bar(2, r_restr_th, 0.55, 'FaceColor',PUR_DK,   'EdgeColor',PUR_DK);
    set(ax,'XTick',[1 2],'XTickLabel',{'Full cohort','Age-matched'},'XLim',[0.4 2.6]);
    ylabel('Effect size (common r)','Color',PUR_DK,'FontWeight','bold');
    title('Whole thalamus — effect size','Color',PUR_DK);
    ax.XColor=PUR_DK; ax.YColor=PUR_DK; grid on; ax.GridColor=PUR_MED; ax.GridAlpha=0.12;

    subplot(1,2,2); ax=gca; set(ax,'Color','w'); hold on
    bar(1, zmean_p1,                    0.55,'FaceColor',PUR_LILAC,'EdgeColor',PUR_MED);
    bar(2, results3.Z_mean(tIdx3),      0.55,'FaceColor',PUR_DK,   'EdgeColor',PUR_DK);
    yline(-1.96,'--','Color',THR_RED,'LineWidth',1.5);
    set(ax,'XTick',[1 2],'XTickLabel',{'Full cohort','Age-matched'},'XLim',[0.4 2.6]);
    ylabel('Mean Z (vs controls)','Color',PUR_DK,'FontWeight','bold');
    title('Whole thalamus — mean Z','Color',PUR_DK);
    ax.XColor=PUR_DK; ax.YColor=PUR_DK; grid on; ax.GridColor=PUR_MED; ax.GridAlpha=0.12;

    sgtitle(sprintf('Whole thalamus: full cohort vs age-restricted (%s)', bandStr), ...
            'Color',PUR_DK,'FontWeight','bold');
    exportgraphics(fT, fullfile(p3_dir,'Compare_Thalamus_Full_vs_AgeRestricted.png'),'Resolution',300);
end

% ---- FIGURE 2: all nuclei, full vs age-restricted ----
if ~isempty(cmpName)
    [~,ordC] = sort(cmpRestr,'descend');   % order by the age-matched result
    fN = figure('Color','w','Position',[100 100 1250 780]);

    % panel A — effect size
    subplot(2,1,1); ax=gca; set(ax,'Color','w'); hold on
    bC = bar([cmpFull(ordC)' cmpRestr(ordC)'], 'EdgeColor','none');
    bC(1).FaceColor = PUR_LILAC; bC(2).FaceColor = PUR_DK;
    set(ax,'XTick',1:numel(ordC),'XTickLabel',cmpName(ordC),'XTickLabelRotation',45);
    ylabel('Effect size (common r)','Color',PUR_DK,'FontWeight','bold');
    title('Effect size per nucleus: full cohort vs age-restricted','Color',PUR_DK);
    legend({'Full cohort','Age-matched'},'Location','best');
    ax.XColor=PUR_DK; ax.YColor=PUR_DK; grid on; ax.GridColor=PUR_MED; ax.GridAlpha=0.12;

    % panel B — mean Z
    subplot(2,1,2); ax=gca; set(ax,'Color','w'); hold on
    bZ = bar([cmpZfull(ordC)' cmpZrestr(ordC)'], 'EdgeColor','none');
    bZ(1).FaceColor = PUR_LILAC; bZ(2).FaceColor = PUR_DK;
    yline(-1.96,'--','Color',THR_RED,'LineWidth',1.5,'DisplayName','Z = -1.96');
    set(ax,'XTick',1:numel(ordC),'XTickLabel',cmpName(ordC),'XTickLabelRotation',45);
    ylabel('Mean Z (vs controls)','Color',PUR_DK,'FontWeight','bold');
    title('Mean Z per nucleus: full cohort vs age-restricted','Color',PUR_DK);
    ax.XColor=PUR_DK; ax.YColor=PUR_DK; grid on; ax.GridColor=PUR_MED; ax.GridAlpha=0.12;

    sgtitle(sprintf('All nuclei: full cohort vs age-restricted (%s)', bandStr), ...
            'Color',PUR_DK,'FontWeight','bold');
    exportgraphics(fN, fullfile(p3_dir,'Compare_AllNuclei_Full_vs_AgeRestricted.png'),'Resolution',300);

    % console companion so the figure's message is also in the log
    nUp = sum(cmpRestr > cmpFull);
    fprintf('\nFull vs age-restricted: effect size INCREASED in %d of %d nuclei.\n', nUp, numel(cmpFull));
end
close all
fprintf('Part 3 complete.\n');

%% ============================================================
%% PART 4 — LEFT vs RIGHT HEMISPHERE COMPARISON
%% (a) Within-subject L vs R asymmetry (paired), per group
%% (b) Between-group reduction by side (is one side more reduced?)
%% For every nucleus + whole thalamus.
%% ============================================================
fprintf('\n============================================================\n')
fprintf('PART 4 — LEFT vs RIGHT HEMISPHERE ANALYSIS\n')
fprintf('============================================================\n\n')

p4_dir = fullfile(base_dir, 'Part4_LeftRight');
if ~exist(p4_dir,'dir'); mkdir(p4_dir); end

% nucleus base names (without Total_ prefix) matching L_/R_ columns
base_nuc = detected;   % auto-detected nuclei (before AN, excluding MTT)
nB = numel(base_nuc);
absAI_ctrl_by = cell(nB,1);   % per-structure per-subject |AI|, controls
absAI_eses_by = cell(nB,1);   % per-structure per-subject |AI|, ESES

results4 = table('Size',[nB 14], ...
    'VariableTypes',{'string','double','double','double','double','double','double','double','double','string','string', ...
                     'double','double','double'}, ...
    'VariableNames',{'Nucleus', ...
                     'Ctrl_Asym_p','ESES_Asym_p', ...        % within-group L vs R paired test
                     'EffectSize_L','EffectSize_R', ...      % group reduction per side
                     'pValue_L','pValue_R', ...
                     'AI_Control','AI_ESES', ...             % mean atrophy index per group
                     'More_Reduced_Side','Asym_Direction', ...
                     'p_AI_ESESvsZero', ...                  % signed: directional atrophy in ESES?
                     'p_AI_ESESvsControl', ...               % signed: ESES direction beyond normal?
                     'p_absAI_ESESvsControl'});               % magnitude: more lopsided than normal?

for b = 1:nB
    nuc = base_nuc{b};
    Lc = ['L_' nuc]; Rc = ['R_' nuc];
    fprintf('\n#### %s ####\n', nuc);

    % pull L and R per group, with covariates
    cL = ctrl2.(Lc); cR = ctrl2.(Rc); eL = eses2.(Lc); eR = eses2.(Rc);
    cAge = double(ctrl2.Age); cSex = ctrl2.Sex; eAge = double(eses2.Age); eSex = eses2.Sex;
    % drop rows with missing
    cok = ~ismissing(cL) & ~ismissing(cR) & ~ismissing(cAge);
    eok = ~ismissing(eL) & ~ismissing(eR) & ~ismissing(eAge);
    cL=cL(cok); cR=cR(cok); cAge=cAge(cok); cSex=cSex(cok);
    eL=eL(eok); eR=eR(eok); eAge=eAge(eok); eSex=eSex(eok);

    % --- (a) within-subject L vs R asymmetry (paired) ---
    dC = cL - cR; dE = eL - eR;
    % adaptive paired test: normal diff -> paired t; else Wilcoxon signed-rank
    if swtest(dC)==0; [~,pAc]=ttest(cL,cR); else; pAc=signrank(cL,cR); end
    if swtest(dE)==0; [~,pAe]=ttest(eL,eR); else; pAe=signrank(eL,eR); end
    % atrophy index PER SUBJECT: 2*(R - L) / total   (total = L + R)
    aiC_vec = 2*(cR-cL)./(cL+cR);
    aiE_vec = 2*(eR-eL)./(eL+eR);
    aiC = mean(aiC_vec); aiE = mean(aiE_vec);
    fprintf('Asymmetry (L vs R): Control p=%.4f | ESES p=%.4f\n', pAc, pAe);
    fprintf('Atrophy index (mean 2*(R-L)/total): Control=%.4f | ESES=%.4f\n', aiC, aiE);

    % --- (a2) IS THERE SIGNIFICANT ONE-SIDED ATROPHY? (either side) ---
    % (i) SIGNED — directional atrophy within ESES: one-sample test of AI vs 0
    if swtest(aiE_vec)==0; [~,pAItoZero]=ttest(aiE_vec); else; pAItoZero=signrank(aiE_vec); end
    % (ii) SIGNED — does ESES direction exceed normal? ESES AI vs Control AI
    if swtest(aiE_vec)==0 && swtest(aiC_vec)==0
        [~,pAIvsCtrl]=ttest2(aiE_vec, aiC_vec);
    else
        pAIvsCtrl=ranksum(aiE_vec, aiC_vec);
    end
    % (iii) MAGNITUDE — more lopsided than normal regardless of side: |AI| ESES vs Control
    absE = abs(aiE_vec); absC = abs(aiC_vec);
    if swtest(absE)==0 && swtest(absC)==0
        [~,pAbsVsCtrl]=ttest2(absE, absC);
    else
        pAbsVsCtrl=ranksum(absE, absC);
    end
    % keep the per-subject |AI| vectors so the summary figure can show the
    % individual patients and their spread (means alone hide why some high-
    % |AI| nuclei are non-significant).
    absAI_ctrl_by{b} = absC(:);
    absAI_eses_by{b} = absE(:);
    % direction label when the signed test is significant
    if pAItoZero < 0.05
        % AI = 2*(R-L)/(L+R). AI>0 means R exceeds L, i.e. the LEFT is the
        % smaller side. (This label was inverted prior to 2026-07-15.)
        if aiE > 0; sideTxt='LEFT smaller (sig)'; else; sideTxt='RIGHT smaller (sig)'; end
    else
        sideTxt='no significant side';
    end
    fprintf('One-sided atrophy tests:\n');
    fprintf('   signed AI vs 0 (ESES):       p=%.4f  -> %s\n', pAItoZero, sideTxt);
    fprintf('   signed AI ESES vs Control:   p=%.4f\n', pAIvsCtrl);
    fprintf('   |AI| ESES vs Control (mag):  p=%.4f\n', pAbsVsCtrl);

    % --- (b) between-group reduction per side (adaptive, age/gender adjusted) ---
    [esL, pL] = sideReduction(cL, cAge, cSex, eL, eAge, eSex);
    [esR, pR] = sideReduction(cR, cAge, cSex, eR, eAge, eSex);
    if esL > esR; moreSide = 'Left'; elseif esR > esL; moreSide = 'Right'; else; moreSide = 'Equal'; end
    fprintf('Reduction effect — Left: %.3f (p=%.4f) | Right: %.3f (p=%.4f) -> more reduced: %s\n', ...
        esL,pL,esR,pR,moreSide);

    if aiE > aiC; adir='ESES more left-dominant'; elseif aiE < aiC; adir='ESES more right-dominant'; else; adir='no change'; end

    results4.Nucleus(b)=string(nuc);
    results4.Ctrl_Asym_p(b)=pAc; results4.ESES_Asym_p(b)=pAe;
    results4.EffectSize_L(b)=esL; results4.EffectSize_R(b)=esR;
    results4.pValue_L(b)=pL; results4.pValue_R(b)=pR;
    results4.AI_Control(b)=aiC; results4.AI_ESES(b)=aiE;
    results4.More_Reduced_Side(b)=string(moreSide);
    results4.Asym_Direction(b)=string(adir);
    results4.p_AI_ESESvsZero(b)=pAItoZero;
    results4.p_AI_ESESvsControl(b)=pAIvsCtrl;
    results4.p_absAI_ESESvsControl(b)=pAbsVsCtrl;
end

% ============================================================
% The computation loop above filled results4 for the whole thalamus AND
% every nucleus. Reporting is now split into two independent families so
% the whole thalamus is never swept into a nucleus-level correction:
%
%   PART 4  — WHOLE THALAMUS ONLY, tested at raw alpha = 0.05.
%   PART 4B — THE NUCLEI (whole thalamus excluded), with Bonferroni
%             across that family (alpha_ai = 0.05/nNuc4) plus the
%             across-nuclei sign test. The divisor follows the number of
%             nuclei actually detected, so excluding a structure (e.g. Hb)
%             automatically loosens the bar rather than leaving it stale.
%
% "Significant" for the greying / figures is defined by the |AI| ESES-vs-
% Control test (p_absAI_ESESvsControl): i.e. "more lopsided than normal,
% either direction". Thalamus uses raw 0.05; nuclei use the Bonferroni bar.
% ============================================================
thIdx  = find(results4.Nucleus == "THALAMUS");
nucIdx = find(results4.Nucleus ~= "THALAMUS");
nNuc4  = numel(nucIdx);
alpha_ai = 0.05 / max(nNuc4,1);     % Bonferroni across the nuclei |AI| family

writetable(results4, '/Users/diontahiri/Desktop/ESES_Results_LeftRight.xlsx');

% ---------- PART 4 : WHOLE THALAMUS ----------
fprintf('\n============================================================\n');
fprintf('PART 4 — WHOLE-THALAMUS ASYMMETRY (tested at raw alpha = 0.05)\n');
fprintf('============================================================\n');
if ~isempty(thIdx)
    t = thIdx(1);
    thSig = results4.p_absAI_ESESvsControl(t) < 0.05;
    fprintf('%-10s  Ctrl asym p=%.4f | ESES asym p=%.4f\n', 'THALAMUS', ...
            results4.Ctrl_Asym_p(t), results4.ESES_Asym_p(t));
    fprintf('  mean AI: Control=%.4f | ESES=%.4f\n', results4.AI_Control(t), results4.AI_ESES(t));
    fprintf('  signed AI vs 0 (ESES):      p=%.4f\n', results4.p_AI_ESESvsZero(t));
    fprintf('  signed AI ESES vs Control:  p=%.4f\n', results4.p_AI_ESESvsControl(t));
    fprintf('  |AI| ESES vs Control (mag): p=%.4f  -> %s at raw 0.05\n', ...
            results4.p_absAI_ESESvsControl(t), string(thSig));
end

% ---------- PART 4B : THE 11 NUCLEI ----------
fprintf('\n============================================================\n');
fprintf('PART 4B — NUCLEUS-LEVEL ASYMMETRY (Bonferroni alpha = %.6f, 0.05/%d)\n', alpha_ai, nNuc4);
fprintf('============================================================\n');
fprintf('%-10s %8s %14s %16s %8s\n','Nucleus','mean_AI','AIvsControl','|AI|vsControl','Bonf?');
fprintf('%s\n', repmat('-',1,62));
for ii = 1:nNuc4
    b = nucIdx(ii);
    pAbs = results4.p_absAI_ESESvsControl(b);
    starC = ''; if results4.p_AI_ESESvsControl(b)<0.05; starC='*'; end
    yn = 'NO ';  if pAbs < alpha_ai; yn='YES'; end
    fprintf('%-10s %8.4f %12.4f%-2s %14.4f %8s\n', results4.Nucleus{b}, ...
        results4.AI_ESES(b), results4.p_AI_ESESvsControl(b), starC, pAbs, yn);
end
fprintf('\n(|AI|vsControl = more lopsided than normal, either side. Bonf? = below %.6f)\n', alpha_ai);

% across-nuclei sign test (whole thalamus excluded — it is their sum)
nLeft=0; nRight=0;
for ii=1:nNuc4
    b=nucIdx(ii);
    if results4.More_Reduced_Side(b)=="Left";  nLeft=nLeft+1; end
    if results4.More_Reduced_Side(b)=="Right"; nRight=nRight+1; end
end
fprintf('\nAcross %d nuclei: Left more reduced in %d, Right more reduced in %d\n', nNuc4, nLeft, nRight);
k = max(nLeft,nRight); ntot = nLeft+nRight;
if ntot>0
    p_sign = 2*sum(arrayfun(@(x) nchoosek(ntot,x), k:ntot))/2^ntot; p_sign=min(p_sign,1);
    fprintf('Sign test (consistency of dominant side): p=%.4f\n', p_sign);
    if p_sign<0.05
        if nLeft>nRight; fprintf('=> LEFT is significantly more reduced across the board.\n');
        else; fprintf('=> RIGHT is significantly more reduced across the board.\n'); end
    else
        fprintf('=> No significant side dominance across the board.\n');
    end
end
fprintf('\n  AI = 2*(R-L)/(L+R):  +ve = LEFT is the smaller side | -ve = RIGHT is the smaller side\n');

% ============================================================
% FIGURES
% ============================================================

% ---- FIG 1: |AI| across nuclei, non-significant bars greyed out ----
% Significance = |AI| ESES-vs-Control below the Bonferroni threshold.
absAI_nuc = abs(results4.AI_ESES(nucIdx));
pAbs_nuc  = results4.p_absAI_ESESvsControl(nucIdx);
sig_nuc   = pAbs_nuc < alpha_ai;
% sort by magnitude for readability
[absSorted, ord] = sort(absAI_nuc, 'descend');
lbls   = results4.Nucleus(nucIdx); lbls = lbls(ord);
sigOrd = sig_nuc(ord);

fF1 = figure('Color','w','Position',[100 100 1150 620]); hold on
for j = 1:numel(absSorted)
    if sigOrd(j); fc = PUR_DK; else; fc = [0.72 0.72 0.72]; end
    bar(j, absSorted(j), 0.72, 'FaceColor', fc, 'EdgeColor','none');
end
set(gca,'XTick',1:numel(absSorted),'XTickLabel',lbls,'XTickLabelRotation',45);
ylabel('|Asymmetry index|  |2(R-L)/total|','Color',PUR_DK,'FontWeight','bold');
title({'Magnitude of thalamic-nucleus asymmetry in ESES', ...
       sprintf('Coloured = significantly more lopsided than controls (|AI|, Bonferroni p<%.4f); grey = not', alpha_ai)}, ...
      'Color',PUR_DK);
% simple legend proxy
hSig = bar(nan,nan,'FaceColor',PUR_DK,'EdgeColor','none');
hNS  = bar(nan,nan,'FaceColor',[0.72 0.72 0.72],'EdgeColor','none');
legend([hSig hNS],{'Significant (Bonferroni)','Not significant'},'Location','best');
ax=gca; ax.XColor=PUR_DK; ax.YColor=PUR_DK; grid on; ax.GridColor=PUR_MED; ax.GridAlpha=0.12;
exportgraphics(fF1, fullfile(p4_dir,'FigA_AbsAI_Nuclei_greyed.png'),'Resolution',300);

% ---- FIG 2: whole thalamus |AI| — ESES vs Control ----
if ~isempty(thIdx)
    t = thIdx(1);
    fF2 = figure('Color','w','Position',[100 100 620 600]);
    vals = [abs(results4.AI_Control(t)) abs(results4.AI_ESES(t))];
    bh = bar(vals, 0.55, 'FaceColor','flat');
    bh.CData(1,:) = PUR_LILAC; bh.CData(2,:) = PUR_DK;
    set(gca,'XTickLabel',{'Control','ESES'});
    ylabel('|Asymmetry index|','Color',PUR_DK,'FontWeight','bold');
    thP = results4.p_absAI_ESESvsControl(t);
    title({'Whole-thalamus asymmetry magnitude', ...
           sprintf('|AI| ESES vs Control: p=%.4f (raw 0.05)', thP)},'Color',PUR_DK);
    ax=gca; ax.XColor=PUR_DK; ax.YColor=PUR_DK; grid on; ax.GridColor=PUR_MED; ax.GridAlpha=0.12;
    exportgraphics(fF2, fullfile(p4_dir,'FigB_AbsAI_Thalamus_vsControl.png'),'Resolution',300);
end

% ---- FIG 3: |AI| ESES vs respective control, with INDIVIDUAL SUBJECTS ----
% Mean bars alone hide why some high-mean nuclei are non-significant. This
% overlays every subject's |AI| as a jittered dot and marks the group median,
% so the spread (the reason for the significance pattern) is visible. A red
% star marks nuclei significant at the nuclei-family Bonferroni bar.
fF3 = figure('Color','w','Position',[100 100 1300 680]);
pairMean = [abs(results4.AI_Control(nucIdx)) abs(results4.AI_ESES(nucIdx))];
bg = bar(pairMean, 'FaceAlpha',0.35, 'EdgeColor','none');
bg(1).FaceColor = PUR_LILAC; bg(2).FaceColor = PUR_DK; hold on
grpOff = [-0.14 0.14];   % x-offset of the two bars within each group
rng(7);
for ii = 1:nNuc4
    b = nucIdx(ii);
    dc = absAI_ctrl_by{b}; de = absAI_eses_by{b};
    % control dots
    if ~isempty(dc)
        jx = ii + grpOff(1) + (rand(numel(dc),1)-0.5)*0.16;
        scatter(jx, dc, 14, PUR_MED, 'filled', 'MarkerFaceAlpha',0.55);
        plot(ii+grpOff(1)+[-0.09 0.09], [median(dc) median(dc)], '-', 'Color',PUR_DEEP,'LineWidth',2);
    end
    % ESES dots
    if ~isempty(de)
        jx = ii + grpOff(2) + (rand(numel(de),1)-0.5)*0.16;
        scatter(jx, de, 16, PUR_DK, 'filled', 'MarkerFaceAlpha',0.65);
        plot(ii+grpOff(2)+[-0.09 0.09], [median(de) median(de)], '-', 'Color',THR_RED,'LineWidth',2);
    end
end
set(gca,'XTick',1:nNuc4,'XTickLabel',results4.Nucleus(nucIdx),'XTickLabelRotation',45);
ylabel('|Asymmetry index|   |2(R-L)/total|','Color',PUR_DK,'FontWeight','bold');
title({'Absolute thalamic asymmetry per nucleus: ESES vs respective control', ...
       sprintf('Bars = group mean · dots = individual subjects · short lines = median · \\ast = Bonferroni p<%.4f', alpha_ai)}, ...
      'Color',PUR_DK);
% legend proxies
hC = bar(nan,nan,'FaceColor',PUR_LILAC,'EdgeColor','none');
hE = bar(nan,nan,'FaceColor',PUR_DK,'EdgeColor','none');
legend([hC hE],{'Control','ESES'},'Location','northeast');
% star significant nuclei above the highest dot
yl = ylim; yspan = yl(2)-yl(1);
for ii=1:nNuc4
    b = nucIdx(ii);
    if results4.p_absAI_ESESvsControl(b) < alpha_ai
        topv = max([absAI_eses_by{b}; absAI_ctrl_by{b}; pairMean(ii,:)']);
        text(ii, topv + 0.04*yspan, char(8727), 'Interpreter','none', ...
             'HorizontalAlignment','center','FontSize',16,'FontWeight','bold','Color',THR_RED);
    end
end
ax=gca; ax.XColor=PUR_DK; ax.YColor=PUR_DK; grid on; ax.GridColor=PUR_MED; ax.GridAlpha=0.12;
exportgraphics(fF3, fullfile(p4_dir,'FigC_AbsAI_Nuclei_vsControl.png'),'Resolution',300);

% ---- FIG 4: whole thalamus |AI| — individual subjects, ESES vs control ----
if ~isempty(thIdx)
    t = thIdx(1);
    fF4 = figure('Color','w','Position',[100 100 560 640]);
    dc = absAI_ctrl_by{t}; de = absAI_eses_by{t};
    % Draw each mean bar as its own solid bar. The earlier single call that
    % combined 'FaceColor','flat'+CData with 'FaceAlpha' rendered the axes
    % face black on some MATLAB builds; separate solid bars avoid that.
    ax = axes(fF4); hold(ax,'on'); set(ax,'Color','w');   % force white plot area
    bar(ax, 1, mean(dc), 0.5, 'FaceColor',PUR_LILAC, 'EdgeColor',PUR_MED, 'LineWidth',0.5);
    bar(ax, 2, mean(de), 0.5, 'FaceColor',[0.78 0.72 0.88], 'EdgeColor',PUR_DK, 'LineWidth',0.5);
    rng(7);
    jx1 = 1 + (rand(numel(dc),1)-0.5)*0.22; scatter(ax, jx1, dc, 22, PUR_MED,'filled','MarkerFaceAlpha',0.6);
    plot(ax, 1+[-0.16 0.16],[median(dc) median(dc)],'-','Color',PUR_DEEP,'LineWidth',2.5);
    jx2 = 2 + (rand(numel(de),1)-0.5)*0.22; scatter(ax, jx2, de, 24, PUR_DK,'filled','MarkerFaceAlpha',0.7);
    plot(ax, 2+[-0.16 0.16],[median(de) median(de)],'-','Color',THR_RED,'LineWidth',2.5);
    set(ax,'XTick',[1 2],'XTickLabel',{'Control','ESES'},'XLim',[0.4 2.6]);
    ylabel(ax,'|Asymmetry index|','Color',PUR_DK,'FontWeight','bold');
    thP = results4.p_absAI_ESESvsControl(t);
    title(ax,{'Whole-thalamus asymmetry magnitude', ...
           sprintf('|AI| ESES vs Control: p=%.4f (raw 0.05)', thP)},'Color',PUR_DK);
    ax.XColor=PUR_DK; ax.YColor=PUR_DK; grid(ax,'on'); ax.GridColor=PUR_MED; ax.GridAlpha=0.12;
    exportgraphics(fF4, fullfile(p4_dir,'FigD_AbsAI_Thalamus_subjects.png'),'Resolution',300);
end
close all
fprintf('Part 4 / 4B complete. Figures: %s\n', p4_dir);

%% ============================================================
%% PART 5 — SEIZURE TYPE COMPARISON (within ESES)
%% Focal(0) vs Generalised(1). The No-seizure group (code 2) is
%% dropped — too few subjects.
%% Runs THE PART 2 ENGINE via catGroupAnalysis and nothing else:
%% adaptive ANCOVA / Mann-Whitney chosen by residual normality,
%% age+gender adjusted, Cohen's d or rank-biserial r,
%% control-referenced Z per group, Bonferroni + BH-FDR.
%% ============================================================
fprintf('\n============================================================\n')
fprintf('PART 5 — SEIZURE TYPE COMPARISON (within ESES)\n')
fprintf('============================================================\n\n')

% Parts 5, 6 and 7 each test the same nVars structures, so they share one
% threshold. Named separately from Part 2/3 so it cannot be inherited by
% accident (a single shared 'alpha_bonf' previously did exactly that).
alpha_bonf567 = 0.05 / nVars;
% Parts 5-7 now run on the whole thalamus only, uncorrected (see the
% catGroupAnalysis single-structure branch). alpha_bonf567 is retained only
% for the function signature; it is not applied when one structure is tested.
fprintf('Parts 5-7: total thalamus only, no multiple-comparison correction.\n\n');

sz_dir = fullfile(base_dir, 'Part5_SeizureType');
if ~exist(sz_dir,'dir'); mkdir(sz_dir); end

% locate the seizure-type column (name gets mangled by readtable, so search)
szCol = '';
for c = eses2.Properties.VariableNames
    if contains(lower(c{1}), 'seizure')
        szCol = c{1}; break
    end
end

if isempty(szCol)
    fprintf('No seizure-type column found in the ESES sheet — Part 5 skipped.\n');
else
    fprintf('Seizure-type column detected: %s\n', szCol);
    fprintf('(No-seizure group dropped — too few subjects.)\n');
    catGroupAnalysis(eses2, ctrl2, szCol, [0 1], {'Focal','Generalised'}, {'Total_THALAMUS'}, ...
        sz_dir, 'SeizureType', '/Users/diontahiri/Desktop/ESES_Results_SeizureType.xlsx', ...
        alpha_bonf567, PUR_LILAC, PUR_MED, PUR_DK, BABY_BLUE);
    fprintf('Part 5 complete. Figures: %s\n', sz_dir);
end

%% ============================================================
%% PART 6 — ESES SPREAD PATTERN (Focal=0 vs Generalised=1)
%% Within ESES. Runs THE PART 2 ENGINE via catGroupAnalysis.
%% All nuclei + whole thalamus.
%% ============================================================
fprintf('\n============================================================\n')
fprintf('PART 6 — ESES SPREAD PATTERN (Focal vs Generalised)\n')
fprintf('============================================================\n\n')

sp_dir = fullfile(base_dir, 'Part6_SpreadPattern');
if ~exist(sp_dir,'dir'); mkdir(sp_dir); end

spCol = '';
for c = eses2.Properties.VariableNames
    if contains(lower(c{1}), 'spread')
        spCol = c{1}; break
    end
end

if isempty(spCol)
    fprintf('No "ESES spread pattern" column found — Part 6 skipped.\n');
else
    fprintf('Spread-pattern column detected: %s\n', spCol);
    spLabels = {'Focal','Generalised'}; spCodes = [0 1];
    catGroupAnalysis(eses2, ctrl2, spCol, spCodes, spLabels, {'Total_THALAMUS'}, ...
        sp_dir, 'SpreadPattern', '/Users/diontahiri/Desktop/ESES_Results_SpreadPattern.xlsx', ...
        alpha_bonf567, PUR_LILAC, PUR_MED, PUR_DK, BABY_BLUE);
    fprintf('Part 6 complete. Figures: %s\n', sp_dir);
end

%% ============================================================
%% PART 7 — AETIOLOGY (Structural=0 vs Other=2; Genetic=1 dropped, n=1)
%% Within ESES. Runs THE PART 2 ENGINE via catGroupAnalysis.
%% Structures with <3 per group are skipped.
%% ============================================================
fprintf('\n============================================================\n')
fprintf('PART 7 — AETIOLOGY (Structural vs Other; Genetic n=1, dropped)\n')
fprintf('============================================================\n\n')

ae_dir = fullfile(base_dir, 'Part7_Aetiology');
if ~exist(ae_dir,'dir'); mkdir(ae_dir); end

aeCol = '';
for c = eses2.Properties.VariableNames
    if contains(lower(c{1}), 'aetiolog') || contains(lower(c{1}), 'etiolog')
        aeCol = c{1}; break
    end
end

if isempty(aeCol)
    fprintf('No "Aetiology" column found — Part 7 skipped.\n');
else
    fprintf('Aetiology column detected: %s\n', aeCol);
    % GENETIC (code 1) is dropped, not Other. The first run showed n=9/1:
    % the Genetic group contains a single patient, so Structural-vs-Genetic is
    % undefined and every structure was skipped for low n. Structural (0) vs
    % Other (2) is the only viable 2-group split in this cohort (~9 vs ~18).
    %
    % CAVEAT: "Other" is a heterogeneous catch-all, not a coherent aetiology.
    % A significant result here means "Structural differs from everything
    % else lumped together", which is weaker than an aetiological contrast.
    aeLabels = {'Structural','Other'}; aeCodes = [0 2];
    fprintf('(Aetiology "Genetic" (code 1) dropped — only 1 patient. Comparing Structural vs Other.)\n');
    fprintf('(NOTE: "Other" is a heterogeneous catch-all — interpret with care.)\n');
    catGroupAnalysis(eses2, ctrl2, aeCol, aeCodes, aeLabels, {'Total_THALAMUS'}, ...
        ae_dir, 'Aetiology', '/Users/diontahiri/Desktop/ESES_Results_Aetiology.xlsx', ...
        alpha_bonf567, PUR_LILAC, PUR_MED, PUR_DK, BABY_BLUE);
    fprintf('Part 7 complete. Figures: %s\n', ae_dir);
end

%% ============================================================
%% PART 8 — ESES DURATION & AGE OF ONSET (ESESTIME sheet)
%% TOTAL THALAMUS ONLY. Two focused regression tests, each using
%% the same covariate-adjusted approach as Part 1.
%%
%% Identity: Age(at scan) = DiagAge + ESESdur. All three together
%% are perfectly collinear, so no model uses all three. Each test
%% below holds CURRENT AGE constant and varies ONE of duration or
%% onset — which is exactly the "compare patients of the same age"
%% design requested.
%%
%%  TEST 1 — DURATION:  Volume ~ ESESdur + Age + Gender
%%     The ESESdur coefficient = the difference in total thalamic
%%     volume per additional year of illness, BETWEEN patients of
%%     the same current age and sex. Answers: "among same-aged
%%     patients, does longer ESES duration mean a different volume?"
%%
%%  TEST 2 — ONSET:     Volume ~ DiagAge + Age + Gender
%%     The DiagAge coefficient = the difference in volume per year
%%     later of diagnosis/onset, again holding current age and sex
%%     constant. Answers: "among same-aged patients, does a younger
%%     ESES onset change volume differently?"
%%
%%  NOTE: because Age is held fixed and Age = DiagAge + ESESdur,
%%  these two coefficients are mathematical mirror images
%%  (beta_ESESdur = -beta_DiagAge). Both are reported for clarity,
%%  but they are ONE finding viewed two ways, not two independent
%%  results. This is stated in the console output.
%%
%%  Each test also reports a Shapiro-Wilk check on its residuals and,
%%  if non-normal, a rank-based Spearman fallback for the key
%%  predictor — mirroring Part 1's adaptive philosophy. Cross-
%%  sectional: association, not longitudinal change.
%% ============================================================
fprintf('\n============================================================\n')
fprintf('PART 8 — ESES DURATION & AGE OF ONSET (total thalamus only)\n')
fprintf('============================================================\n\n')

dur_dir = fullfile(base_dir, 'Part8_DurationOnset');
if ~exist(dur_dir,'dir'); mkdir(dur_dir); end

timeTbl = [];
try
    timeTbl = readtable('/Users/diontahiri/Desktop/ESES+ContrVOLS.xlsx', 'Sheet', 'ESESTIME');
catch
    fprintf('Could not read sheet "ESESTIME" — Part 8 skipped.\n');
end

if ~isempty(timeTbl)
    % ---- locate the required columns -------------------------------
    diagCol = ''; durCol = '';
    for c = timeTbl.Properties.VariableNames
        if contains(lower(c{1}), 'diagage'); diagCol = c{1}; end
        if contains(lower(c{1}), 'esesdur'); durCol = c{1}; end
    end
    if isempty(durCol)
        for c = timeTbl.Properties.VariableNames
            if contains(lower(c{1}), 'dur'); durCol = c{1}; break; end
        end
    end
    hasAge = ismember('Age', timeTbl.Properties.VariableNames);
    hasSex = ismember('Sex', timeTbl.Properties.VariableNames);

    if isempty(diagCol) || isempty(durCol) || ~hasAge || ~hasSex
        fprintf('ESESTIME sheet missing required columns (need DiagAge, ESESdur, Age, Sex) — Part 8 skipped.\n');
    else
        fprintf('Detected columns — DiagAge: %s | ESESdur: %s\n', diagCol, durCol);

        % ---- build total thalamus if not already present -----------
        Tot = 'Total_THALAMUS';
        if ~ismember(Tot, timeTbl.Properties.VariableNames)
            if all(ismember({'L_THALAMUS','R_THALAMUS'}, timeTbl.Properties.VariableNames))
                timeTbl.(Tot) = timeTbl.L_THALAMUS + timeTbl.R_THALAMUS;
            else
                fprintf('No Total_THALAMUS or L/R_THALAMUS columns in ESESTIME — Part 8 skipped.\n');
                Tot = '';
            end
        end

        if ~isempty(Tot)
            diagAge = timeTbl.(diagCol); if ~isnumeric(diagAge); diagAge = str2double(string(diagAge)); end
            esesDur = timeTbl.(durCol);  if ~isnumeric(esesDur); esesDur = str2double(string(esesDur)); end
            tAge = double(timeTbl.Age);
            tSexRaw = timeTbl.Sex;
            if isnumeric(tSexRaw)
                tSex = tSexRaw;
            else
                tSex = double(strcmpi(string(tSexRaw),'F') | strcmpi(string(tSexRaw),'Female'));
            end
            vol = double(timeTbl.(Tot));

            keep = ~isnan(diagAge) & ~isnan(esesDur) & ~isnan(tAge) & ~isnan(tSex) & ~isnan(vol);
            n8 = sum(keep);
            fprintf('Patients with complete Total_THALAMUS + Age/Sex/DiagAge/ESESdur: %d of %d\n', n8, height(timeTbl));

            if n8 < 8
                fprintf('Too few complete rows (%d) for a stable 3-predictor model — Part 8 skipped.\n', n8);
            else
                D = table(vol(keep), esesDur(keep), diagAge(keep), tAge(keep), ...
                          categorical(tSex(keep),[0 1],{'Male','Female'}), ...
                          'VariableNames',{'Volume','ESESdur','DiagAge','Age','Gender'});

                % sanity: confirm the collinearity structure once
                cChk = corr(D.Age, D.DiagAge + D.ESESdur);
                fprintf('Check: corr(Age, DiagAge+ESESdur) = %.3f (expected ~1; that is why\n', cChk);
                fprintf('       each model holds Age fixed and varies only ONE of dur/onset).\n\n');

                % ================= TEST 1 — DURATION =================
                fprintf('--- TEST 1 — DURATION effect (Volume ~ ESESdur + Age + Gender) ---\n');
                m1 = fitlm(D, 'Volume ~ ESESdur + Age + Gender');
                b1  = m1.Coefficients.Estimate(strcmp(m1.CoefficientNames,'ESESdur'));
                p1  = m1.Coefficients.pValue(strcmp(m1.CoefficientNames,'ESESdur'));
                ci1 = coefCI(m1);
                r1  = ci1(strcmp(m1.CoefficientNames,'ESESdur'),:);
                fprintf('  Duration coefficient: %.2f mm^3 per year of illness\n', b1);
                fprintf('  95%% CI: [%.2f, %.2f] | p = %.4f\n', r1(1), r1(2), p1);
                fprintf('  Model: R^2 = %.3f, F-test p = %.4g, N = %d\n', ...
                        m1.Rsquared.Ordinary, coefTest(m1), n8);

                % adaptive residual check + Spearman fallback for the predictor
                rr1 = m1.Residuals.Raw(~isnan(m1.Residuals.Raw));
                if swtest(rr1)==0
                    fprintf('  Residuals ~normal (Shapiro-Wilk OK) -> linear model p above is used.\n');
                else
                    [rsp,psp] = corr(D.ESESdur, D.Volume, 'Type','Spearman');
                    fprintf('  Residuals non-normal -> Spearman fallback: rho=%.3f, p=%.4f\n', rsp, psp);
                    fprintf('  (Spearman is unadjusted for age; the model p remains the primary adjusted result.)\n');
                end

                % ================= TEST 2 — ONSET ====================
                fprintf('\n--- TEST 2 — ONSET effect (Volume ~ DiagAge + Age + Gender) ---\n');
                m2 = fitlm(D, 'Volume ~ DiagAge + Age + Gender');
                b2  = m2.Coefficients.Estimate(strcmp(m2.CoefficientNames,'DiagAge'));
                p2  = m2.Coefficients.pValue(strcmp(m2.CoefficientNames,'DiagAge'));
                ci2 = coefCI(m2);
                r2  = ci2(strcmp(m2.CoefficientNames,'DiagAge'),:);
                fprintf('  Onset (DiagAge) coefficient: %.2f mm^3 per year later of onset\n', b2);
                fprintf('  95%% CI: [%.2f, %.2f] | p = %.4f\n', r2(1), r2(2), p2);
                fprintf('  Model: R^2 = %.3f, F-test p = %.4g, N = %d\n', ...
                        m2.Rsquared.Ordinary, coefTest(m2), n8);

                rr2 = m2.Residuals.Raw(~isnan(m2.Residuals.Raw));
                if swtest(rr2)==0
                    fprintf('  Residuals ~normal (Shapiro-Wilk OK) -> linear model p above is used.\n');
                else
                    [rsp2,psp2] = corr(D.DiagAge, D.Volume, 'Type','Spearman');
                    fprintf('  Residuals non-normal -> Spearman fallback: rho=%.3f, p=%.4f\n', rsp2, psp2);
                    fprintf('  (Spearman is unadjusted for age; the model p remains the primary adjusted result.)\n');
                end

                % ---- the mirror-image note --------------------------
                fprintf('\nNOTE: holding current age constant, duration and onset are the same\n');
                fprintf('axis reversed (beta_ESESdur = %.2f, -beta_DiagAge = %.2f). These are\n', b1, -b2);
                fprintf('ONE finding shown two ways, not two independent tests. p-values match\n');
                fprintf('(p1 = %.4f, p2 = %.4f).\n', p1, p2);

                % ---- figures: partial-regression style scatters -----
                % Duration vs age-adjusted volume (residualise volume on Age+Gender)
                mAdj = fitlm(D, 'Volume ~ Age + Gender');
                volAdj = mAdj.Residuals.Raw;   % volume with age & sex removed

                fD = figure('Color','w','Position',[100 100 800 600]);
                scatter(D.ESESdur, volAdj, 60, PUR_MED, 'filled', 'MarkerFaceAlpha',0.7); hold on
                pf = polyfit(D.ESESdur, volAdj, 1); xx = linspace(min(D.ESESdur),max(D.ESESdur),50);
                plot(xx, polyval(pf,xx), '-', 'Color',PUR_DK,'LineWidth',2);
                xlabel('ESES duration (years)','Color',PUR_DK,'FontWeight','bold')
                ylabel('Total thalamic volume, age & sex adjusted (mm^3)','Color',PUR_DK,'FontWeight','bold')
                title(sprintf('Duration effect (same-age comparison): %.1f mm^3/yr, p=%.3f', b1, p1), ...
                      'Color',PUR_DK,'FontWeight','bold')
                ax=gca; ax.XColor=PUR_DK; ax.YColor=PUR_DK; grid on; ax.GridColor=PUR_MED; ax.GridAlpha=0.12;
                exportgraphics(fD, fullfile(dur_dir,'1_DurationEffect_TotalThalamus.png'),'Resolution',300);

                fO = figure('Color','w','Position',[100 100 800 600]);
                scatter(D.DiagAge, volAdj, 60, BABY_BLUE, 'filled', 'MarkerFaceAlpha',0.8, 'MarkerEdgeColor',PUR_DK); hold on
                pf2 = polyfit(D.DiagAge, volAdj, 1); xx2 = linspace(min(D.DiagAge),max(D.DiagAge),50);
                plot(xx2, polyval(pf2,xx2), '-', 'Color',PUR_DK,'LineWidth',2);
                xlabel('Age at ESES onset / diagnosis (years)','Color',PUR_DK,'FontWeight','bold')
                ylabel('Total thalamic volume, age & sex adjusted (mm^3)','Color',PUR_DK,'FontWeight','bold')
                title(sprintf('Onset effect (same-age comparison): %.1f mm^3/yr, p=%.3f', b2, p2), ...
                      'Color',PUR_DK,'FontWeight','bold')
                ax=gca; ax.XColor=PUR_DK; ax.YColor=PUR_DK; grid on; ax.GridColor=PUR_MED; ax.GridAlpha=0.12;
                exportgraphics(fO, fullfile(dur_dir,'2_OnsetEffect_TotalThalamus.png'),'Resolution',300);
                close all

                % ---- save a small results table ---------------------
                res8 = table( ...
                    {'Duration (ESESdur)';'Onset (DiagAge)'}, ...
                    [b1; b2], [r1(1); r2(1)], [r1(2); r2(2)], [p1; p2], ...
                    [m1.Rsquared.Ordinary; m2.Rsquared.Ordinary], repmat(n8,2,1), ...
                    'VariableNames',{'Predictor','Beta_mm3_per_yr','CI_low','CI_high','pValue','Model_R2','N'});
                writetable(res8, '/Users/diontahiri/Desktop/ESES_Results_DurationOnset.xlsx');

                fprintf('\n=== PART 8 SUMMARY (total thalamus) ===\n');
                fprintf('Duration: %+.1f mm^3/yr (p=%.4f) | Onset: %+.1f mm^3/yr (p=%.4f) | N=%d\n', ...
                        b1, p1, b2, p2, n8);
                fprintf('Interpretation: holding current age & sex constant, each extra year of ESES\n');
                fprintf('duration is associated with the volume change above; equivalently each year\n');
                fprintf('later of onset is associated with the opposite change. Cross-sectional.\n');
                fprintf('Part 8 complete. Figures: %s\n', dur_dir);
            end
        end
    end
end


%% ============================================================
%% ALL DONE
%% ============================================================
fprintf('\n============================================================\n')
fprintf('ALL DONE\n')
fprintf('Part 1 figures:    %s\n', p1_dir)
fprintf('Nucleus figures:   %s/<nucleus>/\n', base_dir)
fprintf('Summary figures:   %s\n', summ_dir)
fprintf('Part 3 (%s):  %s\n', bandStr, p3_dir)
fprintf('Part 4 (L vs R):   %s\n', p4_dir)
fprintf('Part 5 (Seizure):  %s\n', sz_dir)
fprintf('Part 6 (Spread):   %s\n', sp_dir)
fprintf('Part 7 (Aetiology):%s\n', ae_dir)
fprintf('Part 8 (Duration): %s\n', dur_dir)
fprintf('Results Excel:     /Users/diontahiri/Desktop/ (*.xlsx + Seizure/Spread/Aetiology/DurationOnset)\n')
fprintf('============================================================\n')

%% ============================================================
%% LOCAL FUNCTION — adaptive correlation (Pearson if both inputs
%% normal per Shapiro-Wilk, otherwise Spearman). Returns r, p, and
%% which test was used, for transparent reporting.
%% ============================================================
function [r, p, testName] = adaptiveCorr(x, y)
    x = x(:); y = y(:);
    if numel(x) < 3 || std(x,'omitnan')==0 || std(y,'omitnan')==0
        r = NaN; p = NaN; testName = 'n/a';
        return
    end
    try
        hx = swtest(x);
    catch
        hx = 1;   % if swtest itself errors (e.g. too few points), fall back to non-parametric
    end
    try
        hy = swtest(y);
    catch
        hy = 1;
    end
    if hx==0 && hy==0
        [r,p] = corr(x, y, 'Type','Pearson');
        testName = 'Pearson';
    else
        [r,p] = corr(x, y, 'Type','Spearman');
        testName = 'Spearman';
    end
end

%% ============================================================
%% LOCAL FUNCTION — Benjamini-Hochberg FDR correction.
%% Takes a vector of raw p-values, returns adjusted p-values in the
%% SAME order as the input (monotonicity enforced).
%% ============================================================
function adj_p = bhFDR(pvals)
    pvals = pvals(:);
    m = numel(pvals);
    if m == 0
        adj_p = [];
        return
    end
    [p_sorted, order] = sort(pvals);
    adj_sorted = zeros(m,1);
    for i = m:-1:1
        raw = p_sorted(i) * m / i;
        if i == m
            adj_sorted(i) = min(raw,1);
        else
            adj_sorted(i) = min(adj_sorted(i+1), min(raw,1));
        end
    end
    adj_p = zeros(m,1);
    adj_p(order) = adj_sorted;
end

%% ============================================================
%% LOCAL FUNCTION — heteroscedasticity-robust (Huber-White) SE
%% for a single named coefficient of an already-fitted fitlm model.
%%
%% WHY: ANCOVA's ordinary p-value assumes equal residual variance
%% across groups (homoscedasticity). Levene's test rejects that for
%% most structures here — unsurprising, since ESES patients are a
%% mixture and about twice as variable as controls. Robust SEs relax
%% that assumption: the point estimate (beta) is unchanged (OLS stays
%% unbiased), but the standard error, t and p are recomputed in a way
%% that is valid under unequal variance. If the robust p agrees with
%% the classical p, the heteroscedasticity is not driving the result.
%%
%% HC3 estimator (Long & Ervin 2000): the small-sample sandwich form
%% recommended as the default for n of this order. Uses only base
%% MATLAB (no Econometrics Toolbox): builds the hat matrix from the
%% design and forms X'diag(e^2/(1-h)^2)X.
%% ============================================================
function [se_robust, t_robust, p_robust, beta] = robustCoefSE(mdl, coefName)
    se_robust = NaN; t_robust = NaN; p_robust = NaN; beta = NaN;
    try
        X = mdl.Variables;                 % table of predictors + response
        Xd = mdl.Design;                   % numeric design matrix incl intercept
    catch
        Xd = [];
    end
    % Robustly obtain the design matrix across MATLAB versions
    if isempty(Xd) || ~isnumeric(Xd)
        try
            Xd = designMatrix(mdl);
        catch
            return
        end
    end
    idx = find(strcmp(mdl.CoefficientNames, coefName), 1);
    if isempty(idx); return; end
    beta = mdl.Coefficients.Estimate(idx);

    e = mdl.Residuals.Raw;
    keep = ~isnan(e) & all(~isnan(Xd),2);
    Xd = Xd(keep,:); e = e(keep);
    n = size(Xd,1); k = size(Xd,2);
    if n <= k + 1; return; end

    XtX = Xd' * Xd;
    if rcond(XtX) < eps; return; end
    XtXinv = XtX \ eye(k);

    % leverage h_ii = x_i (X'X)^-1 x_i'
    H = sum((Xd * XtXinv) .* Xd, 2);
    H = min(H, 0.9999);                    % guard against division blow-up
    w = (e.^2) ./ ((1 - H).^2);            % HC3 weights
    meat = Xd' * (Xd .* w);                % X' diag(w) X
    Vrob = XtXinv * meat * XtXinv;         % sandwich covariance

    se_robust = sqrt(Vrob(idx,idx));
    t_robust  = beta / se_robust;
    p_robust  = 2 * tcdf(-abs(t_robust), n - k);
end

%% ============================================================
%% LOCAL FUNCTION — between-group reduction for one hemisphere
%% (adaptive: ANCOVA+Cohen's d if residuals normal, else
%%  covariate-adjusted Mann-Whitney + rank-biserial r)
%% ============================================================
function [es, p] = sideReduction(cVol, cAge, cSex, eVol, eAge, eSex)
    Vol = [cVol; eVol];
    Age = [cAge; eAge];
    Sex = [cSex; eSex];
    Grp = categorical([repmat({'Control'},numel(cVol),1); repmat({'ESES'},numel(eVol),1)]);
    Gen = categorical(Sex,[0 1],{'Male','Female'});
    Tb  = table(Vol,Age,Gen,Grp,'VariableNames',{'Volume','Age','Gender','Group'});
    Tb  = rmmissing(Tb);
    mdl = fitlm(Tb,'Volume ~ Group + Age + Gender');
    rr  = mdl.Residuals.Raw(~isnan(mdl.Residuals.Raw));
    if swtest(rr)==0
        ma = mean(Tb.Age);
        ac = predict(mdl,table(categorical({'Control'}),ma,categorical({'Male'}),'VariableNames',{'Group','Age','Gender'}));
        ae = predict(mdl,table(categorical({'ESES'}),   ma,categorical({'Male'}),'VariableNames',{'Group','Age','Gender'}));
        es = (ac-ae)/std(rr);
        gi = find(contains(mdl.CoefficientNames,'ESES'));
        p  = mdl.Coefficients.pValue(gi);
    else
        cov = fitlm(Tb,'Volume ~ Age + Gender');
        ar  = cov.Residuals.Raw;
        [p,~,smw] = ranksum(ar(Tb.Group=='Control'), ar(Tb.Group=='ESES'));
        n1=sum(Tb.Group=='Control'); n2=sum(Tb.Group=='ESES');
        U=smw.ranksum - n1*(n1+1)/2;
        es = abs(1-(2*U)/(n1*n2));
    end
end

%% ============================================================
%% LOCAL FUNCTION — draw one violin with a vertical gradient fill
%% (darker at top, lighter at bottom), soft edges, subtle markers.
%% colorTop / colorBot are RGB triplets; works on any MATLAB with ksdensity.
%% ============================================================
function drawViolin(d, xpos, colorTop, colorBot)
    if numel(d) < 2; return; end
    if nargin < 4 || isempty(colorBot)
        % default: lighten the given top colour toward white for the bottom
        colorBot = colorTop + (1 - colorTop) * 0.55;
    end
    [f, xi] = ksdensity(d);          % kernel density
    f = f / max(f) * 0.38;           % half-width scaling
    n = numel(xi);
    % draw many thin horizontal bands, colour interpolated bottom->top
    for i = 1:n-1
        t   = (i-1)/(n-1);                       % 0 at bottom, 1 at top
        col = colorBot + (colorTop - colorBot)*t;
        patch([xpos-f(i), xpos+f(i), xpos+f(i+1), xpos-f(i+1)], ...
              [xi(i), xi(i), xi(i+1), xi(i+1)], col, ...
              'EdgeColor','none');
    end
    % very soft outline (faint, not bold)
    plot(xpos+f, xi, '-', 'Color', colorTop, 'LineWidth', 0.4);
    plot(xpos-f, xi, '-', 'Color', colorTop, 'LineWidth', 0.4);
    % subtle white quartile markers
    q = quantile(d, [0.25 0.5 0.75]);
    plot([xpos xpos], [q(1) q(3)], '-', 'Color', [1 1 1], 'LineWidth', 1.2);   % IQR (faint)
    plot([xpos-0.05 xpos+0.05], [q(2) q(2)], '-', 'Color', [1 1 1], 'LineWidth', 2.5); % median
end

%% ============================================================
%% LOCAL FUNCTION — format a p-value (or NaN) for table printing
%% ============================================================
function s = ternaryStr(p)
    if isnan(p)
        s = '  n/a';
    elseif p < 0.001
        s = '<0.001';
    else
        s = sprintf('%.4f', p);
    end
end
%% ============================================================
%% LOCAL FUNCTION — run THE PART 2 ENGINE across every structure
%% for a 2-group split of the ESES cohort (seizure type, spread
%% pattern, aetiology). Parts 5, 6 and 7 are each one call to
%% this, so all three run identical statistics to Part 2 and
%% differ ONLY in which column defines the groups.
%%
%% Any level not named in `codes` is dropped (e.g. "No seizure",
%% "Other" aetiology). Z-scores are control-referenced via
%% ctrlTbl. Bonferroni uses alphaB; BH-FDR is applied across the
%% structures actually tested.
%% ============================================================
function catGroupAnalysis(esesTbl, ctrlTbl, grpColName, codes, labels, vars, ...
                          outDir, tag, xlsxPath, alphaB, cLilac, cMed, cDk, cBlue)
    L1 = matlab.lang.makeValidName(labels{1});
    L2 = matlab.lang.makeValidName(labels{2});
    nV = numel(vars);

    varNames = {'Structure', ...
                ['N_' L1], ['N_' L2], ...
                [L1 '_Mean'], [L1 '_SD'], [L2 '_Mean'], [L2 '_SD'], ...
                ['Adj_Mean_' L1], ['Adj_Mean_' L2], ...
                'Beta','pValue','pValue_Bonf_Sig','CohensD', ...
                ['Z_mean_' L1], ['Z_pct_abnormal_' L1], ...
                ['Z_mean_' L2], ['Z_pct_abnormal_' L2], ...
                ['Normality_' L1], ['Normality_' L2], 'Test_Used', ...
                'Age_Effect_p','Age_Balance_p','pValue_FDR','pValue_FDR_Sig'};
    varTypes = [{'string'}, repmat({'double'},1,16), ...
                {'string','string','string'}, repmat({'double'},1,4)];
    res = table('Size',[nV numel(varNames)], ...
                'VariableTypes',varTypes,'VariableNames',varNames);

    grp = esesTbl.(grpColName);
    if ~isnumeric(grp); grp = str2double(string(grp)); end
    age = double(esesTbl.Age);
    sex = double(esesTbl.Sex);

    cAge = double(ctrlTbl.Age);
    cSex = double(ctrlTbl.Sex);

    fprintf('Groups: %s (code %g) vs %s (code %g). Any other level is dropped.\n', ...
            labels{1}, codes(1), labels{2}, codes(2));
    singleStruct = (nV == 1);
    if singleStruct
        fprintf('Single structure (total thalamus) — no multiple-comparison correction applied.\n\n');
    else
        fprintf('Bonferroni threshold = %.6f\n\n', alphaB);
    end

    for v = 1:nV
        vn = vars{v};
        if ~ismember(vn, esesTbl.Properties.VariableNames); continue; end
        if ~ismember(vn, ctrlTbl.Properties.VariableNames); continue; end
        res.Structure(v) = string(vn);

        vol  = double(esesTbl.(vn));
        rVol = double(ctrlTbl.(vn));

        R = adaptiveGroupEngine(vol, age, sex, grp, codes, labels, rVol, cAge, cSex);

        res.(['N_' L1])(v) = R.N_G1;   res.(['N_' L2])(v) = R.N_G2;
        res.Test_Used(v)   = R.Test_Used;
        if ~R.ok
            fprintf('%-18s n=%d/%d — %s\n', vn, R.N_G1, R.N_G2, R.Test_Used);
            res.pValue(v) = NaN;
            continue
        end

        res.([L1 '_Mean'])(v)=R.G1_Mean; res.([L1 '_SD'])(v)=R.G1_SD;
        res.([L2 '_Mean'])(v)=R.G2_Mean; res.([L2 '_SD'])(v)=R.G2_SD;
        res.(['Adj_Mean_' L1])(v)=R.Adj_Mean_G1;
        res.(['Adj_Mean_' L2])(v)=R.Adj_Mean_G2;
        res.Beta(v)=R.Beta; res.pValue(v)=R.pValue; res.CohensD(v)=R.CohensD;
        if singleStruct
            res.pValue_Bonf_Sig(v) = double(R.pValue < 0.05);   % raw 0.05, no correction
        else
            res.pValue_Bonf_Sig(v) = double(R.pValue < alphaB);
        end
        res.(['Z_mean_' L1])(v)=R.Z_mean_G1; res.(['Z_pct_abnormal_' L1])(v)=R.Z_pct_abn_G1;
        res.(['Z_mean_' L2])(v)=R.Z_mean_G2; res.(['Z_pct_abnormal_' L2])(v)=R.Z_pct_abn_G2;
        res.(['Normality_' L1])(v)=R.Normality_G1;
        res.(['Normality_' L2])(v)=R.Normality_G2;
        res.Age_Effect_p(v)=R.Age_Effect_p; res.Age_Balance_p(v)=R.Age_Balance_p;

        fprintf('%-18s n=%d/%d | %-13s p=%.4f | Beta=%8.2f | d/r=%.3f | Z: %.2f vs %.2f\n', ...
            vn, R.N_G1, R.N_G2, R.Test_Used, R.pValue, R.Beta, R.CohensD, ...
            R.Z_mean_G1, R.Z_mean_G2);

        % ---- FIGURES (same three views Part 2 opens with) ----
        try
            fB = figure('Color','w','Position',[100 100 620 540]); hold on
            gAll = [repmat(labels(1),numel(R.v1),1); repmat(labels(2),numel(R.v2),1)];
            boxplot([R.v1; R.v2], categorical(gAll,labels), 'Colors', cDk);
            hb=findobj(gca,'Tag','Box'); cset={cLilac,cMed};
            for j=1:numel(hb)
                patch(get(hb(j),'XData'),get(hb(j),'YData'),cset{min(j,2)}, ...
                      'FaceAlpha',0.7,'EdgeColor',cDk);
            end
            ylabel([strrep(vn,'_','\_') ' (mm^3)'],'Color',cDk,'FontWeight','bold');
            title(sprintf('%s — %s (n=%d) vs %s (n=%d), p=%.3f', strrep(vn,'_','\_'), ...
                  labels{1}, R.N_G1, labels{2}, R.N_G2, R.pValue),'Color',cDk,'FontWeight','bold');
            exportgraphics(fB, fullfile(outDir,[vn '_1_BoxPlot.png']),'Resolution',300);
            close(fB)
        catch
        end
        try
            fH = figure('Color','w','Position',[100 100 760 520]);
            histoPair(R.v1, R.v2, cLilac, cMed, labels{1}, labels{2}, 18, 1.0);
            legend('Location','best'); xlabel('Volume (mm^3)');
            title(['Distribution — ' strrep(vn,'_','\_') ' (' tag ')'],'Color',cDk,'FontWeight','bold');
            exportgraphics(fH, fullfile(outDir,[vn '_2_Histogram.png']),'Resolution',400);
            close(fH)
        catch
        end
        try
            okS = ~isnan(vol) & ~isnan(age) & ismember(grp,codes);
            fS = figure('Color','w','Position',[100 100 680 540]); hold on
            i1 = okS & grp==codes(1); i2 = okS & grp==codes(2);
            scatter(age(i1),vol(i1),55,'filled','MarkerFaceColor',cLilac,'MarkerFaceAlpha',0.75,'DisplayName',labels{1});
            scatter(age(i2),vol(i2),55,'filled','MarkerFaceColor',cBlue, 'MarkerFaceAlpha',0.75,'DisplayName',labels{2});
            if sum(i1)>1; p1=polyfit(age(i1),vol(i1),1); x1=linspace(min(age(i1)),max(age(i1)),50);
                plot(x1,polyval(p1,x1),'-','Color',cDk,'LineWidth',2,'HandleVisibility','off'); end
            if sum(i2)>1; p2=polyfit(age(i2),vol(i2),1); x2=linspace(min(age(i2)),max(age(i2)),50);
                plot(x2,polyval(p2,x2),'-','Color',cBlue*0.7,'LineWidth',2,'HandleVisibility','off'); end
            xlabel('Age (years)'); ylabel('Volume (mm^3)');
            title(['Volume vs Age — ' strrep(vn,'_','\_')],'Color',cDk,'FontWeight','bold');
            legend('Location','best'); grid on
            exportgraphics(fS, fullfile(outDir,[vn '_3_ScatterAge.png']),'Resolution',300);
            close(fS)
        catch
        end
    end

    % ---- BH-FDR across the structures actually tested ----
    valid = find(~ismissing(res.Structure) & ~isnan(res.pValue));
    if ~isempty(valid)
        if singleStruct
            res.pValue_FDR(valid) = res.pValue(valid);          % nothing to correct
            res.pValue_FDR_Sig(valid) = double(res.pValue(valid) < 0.05);
        else
            res.pValue_FDR(valid) = bhFDR(res.pValue(valid));
            res.pValue_FDR_Sig(valid) = double(res.pValue_FDR(valid) < 0.05);
        end
    end

    % ---- summary ----
    fprintf('\n=== %s SUMMARY (%s vs %s) ===\n', tag, labels{1}, labels{2});
    if singleStruct
        % Total thalamus only — no correction columns.
        fprintf('%-18s %6s %6s %10s %6s %8s %8s %s\n', ...
                'Structure',['n' L1(1:min(3,end))],['n' L2(1:min(3,end))], ...
                'p','Sig05','d/r',['Z_' L2(1:min(3,end))],'Test');
        fprintf('%s\n', repmat('-',1,80));
        for v = 1:nV
            if ismissing(res.Structure(v)); continue; end
            ps = ternaryStr(res.pValue(v));
            ss = 'NO '; if res.pValue(v) < 0.05; ss='YES'; end
            fprintf('%-18s %6d %6d %10s %6s %8.3f %8.2f %s\n', ...
                res.Structure{v}, res.(['N_' L1])(v), res.(['N_' L2])(v), ps, ss, ...
                res.CohensD(v), res.(['Z_mean_' L2])(v), res.Test_Used{v});
        end
    else
    fprintf('%-18s %6s %6s %10s %6s %8s %8s %8s %s\n', ...
            'Structure',['n' L1(1:min(3,end))],['n' L2(1:min(3,end))], ...
            'p','Bonf','FDR','d/r',['Z_' L2(1:min(3,end))],'Test');
    fprintf('%s\n', repmat('-',1,94));
    for v = 1:nV
        if ismissing(res.Structure(v)); continue; end
        ps = ternaryStr(res.pValue(v));
        bs = 'NO '; if res.pValue_Bonf_Sig(v)==1; bs='YES'; end
        fs = 'NO '; if res.pValue_FDR_Sig(v)==1;  fs='YES'; end
        fprintf('%-18s %6d %6d %10s %6s %8s %8.3f %8.2f %s\n', ...
            res.Structure{v}, res.(['N_' L1])(v), res.(['N_' L2])(v), ps, bs, fs, ...
            res.CohensD(v), res.(['Z_mean_' L2])(v), res.Test_Used{v});
    end
    end
    fprintf(['\nTest_Used is chosen per structure by Shapiro-Wilk on the ANCOVA\n' ...
             'residuals: ANCOVA if normal, else Mann-Whitney on age/sex residuals.\n' ...
             'Beta = %s - %s (negative = %s smaller). d/r = Cohen''s d (ANCOVA)\n' ...
             'or rank-biserial r (Mann-Whitney). Z is vs the CONTROL model.\n'], ...
             labels{2}, labels{1}, labels{2});
    fprintf('Full table: %s\n', xlsxPath);
    writetable(res, xlsxPath);
end

%% ============================================================
%% LOCAL FUNCTION — grouped box drawn at an arbitrary x position
%% Quartile box + median + 1.5*IQR whiskers + outlier markers.
%% Unlike boxplot() this can be placed at any x, works on a log
%% axis, and lets Control/ESES sit side by side per nucleus.
%% Caller is responsible for `hold on`.
%% ============================================================
function drawBoxAt(d, xpos, halfW, faceCol, edgeCol)
    d = d(~isnan(d)); d = d(:);
    if numel(d) < 2; return; end
    q  = quantile(d, [0.25 0.5 0.75]);
    iq = q(3) - q(1);
    loW = min(d(d >= q(1) - 1.5*iq));
    hiW = max(d(d <= q(3) + 1.5*iq));
    if isempty(loW); loW = min(d); end
    if isempty(hiW); hiW = max(d); end
    % box
    patch([xpos-halfW, xpos+halfW, xpos+halfW, xpos-halfW], ...
          [q(1), q(1), q(3), q(3)], faceCol, ...
          'EdgeColor', edgeCol, 'LineWidth', 0.9, 'FaceAlpha', 0.85);
    % median
    plot([xpos-halfW, xpos+halfW], [q(2) q(2)], '-', ...
         'Color', edgeCol, 'LineWidth', 2.0);
    % whiskers
    plot([xpos xpos], [q(3) hiW], '-', 'Color', edgeCol, 'LineWidth', 0.9);
    plot([xpos xpos], [loW q(1)], '-', 'Color', edgeCol, 'LineWidth', 0.9);
    plot([xpos-halfW*0.5, xpos+halfW*0.5], [hiW hiW], '-', 'Color', edgeCol, 'LineWidth', 0.9);
    plot([xpos-halfW*0.5, xpos+halfW*0.5], [loW loW], '-', 'Color', edgeCol, 'LineWidth', 0.9);
    % outliers
    out = d(d < loW | d > hiW);
    if ~isempty(out)
        plot(repmat(xpos, numel(out), 1), out, 'o', ...
             'MarkerSize', 3, 'MarkerEdgeColor', edgeCol, 'MarkerFaceColor','none');
    end
end

%% ============================================================
%% LOCAL FUNCTION — two-group histogram with smooth density curves
%% Both groups share one set of bin edges (otherwise the two
%% histograms are not visually comparable), Y is probability
%% density (so unequal group sizes do not make one group look
%% taller purely from n), and a kernel-density curve is drawn on
%% top of each. The curve is what shows the bell shape; the bins
%% show the raw data it was estimated from.
%% Caller sets xlabel/title/legend.
%% ============================================================
function histoPair(d1, d2, col1, col2, name1, name2, nbins, smoothMult)
    d1 = d1(~isnan(d1)); d1 = d1(:);
    d2 = d2(~isnan(d2)); d2 = d2(:);
    both = [d1; d2];
    if isempty(both); return; end
    lo = min(both); hi = max(both);
    if hi <= lo; lo = lo - 0.5; hi = hi + 0.5; end
    pad   = 0.06*(hi - lo);
    lo    = lo - pad; hi = hi + pad;
    edges = linspace(lo, hi, nbins+1);

    histogram(d1, edges, 'Normalization','pdf', 'FaceColor',col1, ...
              'FaceAlpha',0.45, 'EdgeColor','none', 'DisplayName',name1); hold on
    histogram(d2, edges, 'Normalization','pdf', 'FaceColor',col2, ...
              'FaceAlpha',0.45, 'EdgeColor','none', 'DisplayName',name2);

    xq = linspace(lo, hi, 400);
    plotKD(d1, xq, col1*0.55, [name1 ' (density)'], smoothMult);
    plotKD(d2, xq, col2*0.55, [name2 ' (density)'], smoothMult);
    ylabel('Probability density');
    grid on; box off
end

%% ============================================================
%% LOCAL FUNCTION — single-group histogram with density curve.
%% refNormal=true overlays a standard normal N(0,1), i.e. the
%% distribution the patients would follow if they were drawn from
%% the control model — so the leftward shift is read directly.
%% ============================================================
function histoSingle(d, col, nameStr, nbins, smoothMult, refNormal)
    d = d(~isnan(d)); d = d(:);
    if isempty(d); return; end
    lo = min(d); hi = max(d);
    if refNormal; lo = min(lo, -3); hi = max(hi, 3); end
    if hi <= lo; lo = lo - 0.5; hi = hi + 0.5; end
    pad   = 0.06*(hi - lo);
    lo    = lo - pad; hi = hi + pad;
    edges = linspace(lo, hi, nbins+1);

    histogram(d, edges, 'Normalization','pdf', 'FaceColor',col, ...
              'FaceAlpha',0.55, 'EdgeColor','none', 'DisplayName',nameStr); hold on
    xq = linspace(lo, hi, 400);
    plotKD(d, xq, col*0.55, [nameStr ' (density)'], smoothMult);
    if refNormal
        plot(xq, normpdf(xq, 0, 1), '--', 'Color',[0.45 0.45 0.45], ...
             'LineWidth',1.6, 'DisplayName','Control reference N(0,1)');
    end
    ylabel('Probability density');
    grid on; box off
end

%% ============================================================
%% LOCAL FUNCTION — kernel-density curve helper for the two above.
%% Silverman rule-of-thumb bandwidth, robustified with the IQR so a
%% single outlier cannot over-smooth the curve into a flat blob.
%% ============================================================
function plotKD(d, xq, col, nameStr, smoothMult)
    if numel(d) < 3; return; end
    sd = std(d);
    if sd <= 0; return; end
    rb = iqr(d)/1.349;
    if rb > 0; sd = min(sd, rb); end
    bw = smoothMult * 0.9 * sd * numel(d)^(-1/5);
    if ~(bw > 0); return; end
    fq = ksdensity(d, xq, 'Bandwidth', bw);
    plot(xq, fq, '-', 'Color', col, 'LineWidth', 2.2, 'DisplayName', nameStr);
end

%% ============================================================
%% LOCAL FUNCTION — THE SHARED 2-GROUP ANALYSIS ENGINE
%% This is Part 2's per-structure analysis, generalised so the
%% grouping variable can be anything (Control/ESES, Focal/
%% Generalised, Structural/Genetic). Parts 3, 5, 6 and 7 all run
%% THIS and nothing else, so they cannot drift apart.
%%
%% Identical logic to Part 2:
%%   - Shapiro-Wilk on each group's RAW volumes (descriptive)
%%   - ttest2 on age between groups (covariate balance)
%%   - fitlm  Volume ~ Group + Age + Gender
%%   - Shapiro-Wilk on the MODEL RESIDUALS -> chooses ONE test:
%%       normal     -> ANCOVA: group coefficient + p, Cohen's d
%%                     from adjusted means / residual SD
%%       not normal -> residualise Volume ~ Age + Gender, then
%%                     Mann-Whitney on residuals; rank-biserial r
%%   - Beta is ALWAYS G2 - G1 (negative = G2 smaller), in both
%%     branches, matching the Part 2 sign convention.
%%
%% Z-scores stay CONTROL-referenced even when both groups are
%% ESES subgroups: controls remain the normative baseline and
%% each group is scored against it, so Z_mean_<G> is comparable
%% across every part. refVol/refAge/refSex are the control data.
%% For Part 2 itself G1 IS the controls, so Z_mean_G1 lands at
%% ~0 by construction and acts as a sanity check.
%%
%% Returns a struct; the caller decides what to store.
%% ============================================================
function R = adaptiveGroupEngine(vol, age, sex, grp, codes, labels, refVol, refAge, refSex)
    R = struct( ...
        'N_G1',0,'N_G2',0, ...
        'G1_Mean',NaN,'G1_SD',NaN,'G2_Mean',NaN,'G2_SD',NaN, ...
        'Adj_Mean_G1',NaN,'Adj_Mean_G2',NaN, ...
        'Beta',NaN,'pValue',NaN,'CohensD',NaN, ...
        'Z_mean_G1',NaN,'Z_pct_abn_G1',NaN,'Z_mean_G2',NaN,'Z_pct_abn_G2',NaN, ...
        'Z_vec_G1',[],'Z_vec_G2',[], ...
        'Normality_G1',"n/a",'Normality_G2',"n/a", ...
        'Test_Used',"skipped (low n)",'Age_Effect_p',NaN,'Age_Balance_p',NaN, ...
        'v1',[],'v2',[],'ok',false);

    vol = double(vol(:)); age = double(age(:));
    sex = double(sex(:)); grp = double(grp(:));
    nMin = min([numel(vol) numel(age) numel(sex) numel(grp)]);
    vol=vol(1:nMin); age=age(1:nMin); sex=sex(1:nMin); grp=grp(1:nMin);

    keepR = ~isnan(vol) & ~isnan(age) & ~isnan(sex) & ~isnan(grp);
    vol=vol(keepR); age=age(keepR); sex=sex(keepR); grp=grp(keepR);

    % Only the two requested codes. Any other level (e.g. "No seizure",
    % "Other" aetiology) is dropped here by construction.
    inC = ismember(grp, codes);
    vol=vol(inC); age=age(inC); sex=sex(inC); grp=grp(inC);

    g1 = (grp==codes(1)); g2 = (grp==codes(2));
    R.N_G1 = sum(g1); R.N_G2 = sum(g2);
    v1 = vol(g1); v2 = vol(g2);
    R.v1 = v1; R.v2 = v2;
    if R.N_G1 < 3 || R.N_G2 < 3; return; end

    R.G1_Mean=mean(v1); R.G1_SD=std(v1);
    R.G2_Mean=mean(v2); R.G2_SD=std(v2);

    % raw-data normality, per group (descriptive only — the test choice
    % below is made on the model residuals, not on these)
    try
        if swtest(v1)==0; R.Normality_G1="Normal"; else; R.Normality_G1="Non-normal"; end
    catch; R.Normality_G1="n/a";
    end
    try
        if swtest(v2)==0; R.Normality_G2="Normal"; else; R.Normality_G2="Non-normal"; end
    catch; R.Normality_G2="n/a";
    end
    try
        [~,R.Age_Balance_p] = ttest2(age(g1), age(g2));
    catch
    end

    oneSex = numel(unique(sex)) < 2;
    Grp = categorical(grp, codes, labels);
    if oneSex
        % a Gender dummy would be all-zero and the design rank-deficient
        T   = table(vol, age, Grp, 'VariableNames',{'Volume','Age','Group'});
        frm = 'Volume ~ Group + Age'; frmC = 'Volume ~ Age';
    else
        Gen = categorical(sex,[0 1],{'Male','Female'});
        T   = table(vol, age, Gen, Grp, 'VariableNames',{'Volume','Age','Gender','Group'});
        frm = 'Volume ~ Group + Age + Gender'; frmC = 'Volume ~ Age + Gender';
    end
    T = rmmissing(T);

    try
        mdl = fitlm(T, frm);
        ai = find(strcmp(mdl.CoefficientNames,'Age'),1);
        if ~isempty(ai); R.Age_Effect_p = mdl.Coefficients.pValue(ai); end

        raw_r = mdl.Residuals.Raw(~isnan(mdl.Residuals.Raw));
        hr = 1;
        try; hr = swtest(raw_r); catch; hr = 1; end

        % Locate the Group dummy. Use the EXACT expected name rather than a
        % substring search: with labels like 'Genetic' a contains() search
        % could in principle collide with 'Gender_Female'. The dummy for a
        % categorical predictor named Group is always Group_<level2>.
        gname = ['Group_' matlab.lang.makeValidName(labels{2})];
        gi = find(strcmp(mdl.CoefficientNames, gname), 1);
        if isempty(gi)
            % fallback: the only coefficient starting with 'Group'
            gi = find(startsWith(mdl.CoefficientNames, 'Group'), 1);
        end

        if hr == 0 && ~isempty(gi)
            R.Test_Used = "ANCOVA";
            ma = mean(T.Age);
            if oneSex
                t1 = table(categorical(labels(1),labels), ma, 'VariableNames',{'Group','Age'});
                t2 = table(categorical(labels(2),labels), ma, 'VariableNames',{'Group','Age'});
            else
                t1 = table(categorical(labels(1),labels), ma, categorical({'Male'}), ...
                           'VariableNames',{'Group','Age','Gender'});
                t2 = table(categorical(labels(2),labels), ma, categorical({'Male'}), ...
                           'VariableNames',{'Group','Age','Gender'});
            end
            R.Adj_Mean_G1 = predict(mdl,t1);
            R.Adj_Mean_G2 = predict(mdl,t2);
            R.CohensD = (R.Adj_Mean_G1 - R.Adj_Mean_G2)/std(raw_r);
            R.Beta    = mdl.Coefficients.Estimate(gi);   % = G2 - G1
            R.pValue  = mdl.Coefficients.pValue(gi);
        else
            R.Test_Used = "Mann-Whitney";
            covm = fitlm(T, frmC);
            ar   = covm.Residuals.Raw;
            a1 = ar(T.Group==labels{1}); a2 = ar(T.Group==labels{2});
            [R.pValue,~,smw] = ranksum(a1, a2);
            n1 = numel(a1); n2 = numel(a2);
            U  = smw.ranksum - n1*(n1+1)/2;
            R.CohensD = abs(1-(2*U)/(n1*n2));   % rank-biserial r
            % Adjusted means/Beta still come from the ANCOVA `mdl` fitted
            % above: non-normal residuals invalidate its p-value, not its
            % point estimate. Using raw means here would drop the age/sex
            % adjustment for exactly these structures.
            ma = mean(T.Age);
            if oneSex
                t1 = table(categorical(labels(1),labels), ma, 'VariableNames',{'Group','Age'});
                t2 = table(categorical(labels(2),labels), ma, 'VariableNames',{'Group','Age'});
            else
                t1 = table(categorical(labels(1),labels), ma, categorical({'Male'}), ...
                           'VariableNames',{'Group','Age','Gender'});
                t2 = table(categorical(labels(2),labels), ma, categorical({'Male'}), ...
                           'VariableNames',{'Group','Age','Gender'});
            end
            R.Adj_Mean_G1 = predict(mdl,t1);
            R.Adj_Mean_G2 = predict(mdl,t2);
            if ~isempty(gi)
                R.Beta = mdl.Coefficients.Estimate(gi);     % adjusted, G2 - G1
            else
                R.Beta = R.Adj_Mean_G2 - R.Adj_Mean_G1;
            end
        end
        R.ok = true;
    catch
        R.Test_Used = "error";
        return
    end

    % ---- CONTROL-referenced Z-scores, per group ----------------------
    try
        rv = double(refVol(:)); ra = double(refAge(:)); rs = double(refSex(:));
        nR = min([numel(rv) numel(ra) numel(rs)]);
        rv=rv(1:nR); ra=ra(1:nR); rs=rs(1:nR);
        rk = ~isnan(rv) & ~isnan(ra) & ~isnan(rs);
        rv=rv(rk); ra=ra(rk); rs=rs(rk);
        if numel(rv) >= 5
            rOneSex = numel(unique(rs)) < 2;
            if rOneSex
                Tr  = table(rv, ra, 'VariableNames',{'Volume','Age'});
                cm  = fitglm(Tr,'Volume ~ Age','Distribution','normal','Link','identity');
            else
                rG  = categorical(rs,[0 1],{'Male','Female'});
                Tr  = table(rv, ra, rG, 'VariableNames',{'Volume','Age','Gender'});
                cm  = fitglm(Tr,'Volume ~ Age + Gender','Distribution','normal','Link','identity');
            end
            [~,mu,sg] = zscore(cm.Residuals.Raw);
            if sg > 0
                R.Z_mean_G1 = NaN; R.Z_mean_G2 = NaN;
                [R.Z_mean_G1, R.Z_pct_abn_G1, R.Z_vec_G1] = zFor(vol(g1), age(g1), sex(g1), cm, mu, sg, rOneSex);
                [R.Z_mean_G2, R.Z_pct_abn_G2, R.Z_vec_G2] = zFor(vol(g2), age(g2), sex(g2), cm, mu, sg, rOneSex);
            end
        end
    catch
    end
end

%% ============================================================
%% LOCAL FUNCTION — score one group against the control model.
%% Split out so both groups are scored by identical code.
%% ============================================================
function [zm, zpct, zvec] = zFor(v, a, s, cm, mu, sg, rOneSex)
    zm = NaN; zpct = NaN; zvec = [];
    if isempty(v); return; end
    if rOneSex
        Tq = table(a(:), 'VariableNames',{'Age'});
    else
        Tq = table(a(:), categorical(s(:),[0 1],{'Male','Female'}), ...
                   'VariableNames',{'Age','Gender'});
    end
    z = (v(:) - predict(cm, Tq));
    z = (z - mu)/sg;
    z = z(~isnan(z));
    if isempty(z); return; end
    zm   = mean(z);
    zpct = 100*sum(z < -1.96)/numel(z);
    zvec = z;             % per-subject Z, for callers that plot/export
end
