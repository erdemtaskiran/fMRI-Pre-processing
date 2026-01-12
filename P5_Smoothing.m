% P5: Spatial Smoothing
% Apply Gaussian smoothing to normalized functional images
% Run AFTER P4 (Normalization)
% Output: swa*.nii (smoothed, warped, slice-time corrected)
clear

% Add SPM12 to path if needed
% addpath('/path/to/spm12');  % Uncomment and set your path if SPM isn't loaded
spm('defaults', 'FMRI');
spm_jobman('initcfg');

% Base BIDS directory
bids_root = '/Users/erdemtaskiran/Desktop/Nifti_Files_Sexual';
subjfolder = dir([bids_root '/sub*']);

% Smoothing parameters
% FWHM (Full Width at Half Maximum) in mm
% Rule of thumb: 2-3x your voxel size
% Your voxels: 2mm isotropic -> recommended FWHM: 4-6mm
fwhm = [6 6 6];  % 6mm isotropic smoothing (adjust if needed)

fprintf('=== P5: SPATIAL SMOOTHING ===\n');
fprintf('FWHM: [%d %d %d] mm\n', fwhm(1), fwhm(2), fwhm(3));
fprintf('Input: wa*.nii (normalized images)\n');
fprintf('Output: swa*.nii (smoothed + normalized images)\n\n');

clear matlabbatch
job_counter = 0;

for subji = 1:length(subjfolder)
    fprintf('Setting up smoothing for subject %d (%s)...\n', subji, subjfolder(subji).name);

    subj_id = subjfolder(subji).name;

    % Get all normalized functional runs (wa*.nii files)
    norm_files = dir([bids_root '/' subj_id '/func/wa' subj_id '_task-sexual_*_bold.nii']);

    if isempty(norm_files)
        fprintf('  Warning: No normalized files found for %s\n', subj_id);
        fprintf('  Expected files like: wa%s_task-sexual_run-*_bold.nii\n', subj_id);
        continue;
    end

    fprintf('  Found %d normalized runs\n', length(norm_files));

    % Process each normalized run
    for runi = 1:length(norm_files)
        job_counter = job_counter + 1;

        norm_path = [bids_root '/' subj_id '/func/' norm_files(runi).name];

        fprintf('  Setting up run %d/%d: %s\n', runi, length(norm_files), norm_files(runi).name);

        try
            % Get all volumes in this normalized run
            v = spm_vol(norm_path);
            fprintf('    Found %d volumes to smooth\n', length(v));

            % Set up smoothing job for all volumes in this run
            for imagei = 1:length(v)
                matlabbatch{job_counter}.spm.spatial.smooth.data{imagei,1} = ...
                    [norm_path ',' num2str(imagei)];
            end

            % Smoothing parameters
            matlabbatch{job_counter}.spm.spatial.smooth.fwhm = fwhm;
            matlabbatch{job_counter}.spm.spatial.smooth.dtype = 0;  % Same data type as input
            matlabbatch{job_counter}.spm.spatial.smooth.im = 0;     % No implicit masking
            matlabbatch{job_counter}.spm.spatial.smooth.prefix = 's';  % Output prefix

            fprintf('    Job configured successfully\n');

        catch ME
            fprintf('    Error setting up smoothing: %s\n', ME.message);
            job_counter = job_counter - 1;
        end
    end
end

% Run the smoothing jobs
if job_counter > 0
    fprintf('\n=== RUNNING SMOOTHING ===\n');
    fprintf('Processing %d functional runs...\n', job_counter);
    fprintf('This may take a few minutes...\n');

    try
        spm_jobman('run', matlabbatch);
        fprintf('\n✅ P5 Smoothing completed successfully!\n');

        % Display what was created
        fprintf('\nOutput files created for each functional run:\n');
        fprintf('- swa*.nii: Smoothed normalized functional images\n');
        fprintf('- Smoothing kernel: FWHM = [%d %d %d] mm\n', fwhm(1), fwhm(2), fwhm(3));

        fprintf('\nProcessing chain completed:\n');
        fprintf('1. ✅ Slice-time correction: a*.nii\n');
        fprintf('2. ✅ Anatomical segmentation: c1, c2, c3, m*, y_*.nii\n');
        fprintf('3. ✅ Realignment: rp_*.txt, mean*.nii\n');
        fprintf('4. ✅ Skull stripping: ss_m*.nii\n');
        fprintf('5. ✅ Coregistration: Functional aligned to anatomical\n');
        fprintf('6. ✅ Normalization: wa*.nii in MNI space\n');
        fprintf('7. ✅ Smoothing: swa*.nii (FWHM = %dmm)\n', fwhm(1));

        fprintf('\nNext step: GLM / First-level analysis\n');

        % Verify some output files were created
        fprintf('\nVerifying smoothed files were created:\n');
        for subji = 1:min(3, length(subjfolder))  % Check first 3 subjects
            subj_id = subjfolder(subji).name;
            smooth_files = dir([bids_root '/' subj_id '/func/swa' subj_id '_task-*_bold.nii']);
            if ~isempty(smooth_files)
                fprintf('✅ %s: %d smoothed runs created\n', subj_id, length(smooth_files));
            else
                fprintf('❌ %s: no smoothed files found\n', subj_id);
            end
        end

    catch ME
        fprintf('\n❌ Error during smoothing: %s\n', ME.message);
        fprintf('Check that normalized files exist (wa*.nii)\n');
    end

else
    fprintf('\n❌ No normalized runs found to smooth!\n');
    fprintf('Make sure P4 (Normalization) completed successfully.\n');
    fprintf('Expected files: wa[subject]_task-sexual_run-*_bold.nii\n');
end

% Final summary
fprintf('\n=== SMOOTHING SUMMARY ===\n');
fprintf('FWHM: [%d %d %d] mm (isotropic)\n', fwhm(1), fwhm(2), fwhm(3));
fprintf('Input prefix: wa (normalized)\n');
fprintf('Output prefix: swa (smoothed + normalized)\n');
fprintf('Total runs processed: %d\n', job_counter);

fprintf('\n=== SMOOTHING PARAMETER GUIDE ===\n');
fprintf('Your voxel size: 2mm isotropic\n');
fprintf('Current FWHM: %dmm\n', fwhm(1));
fprintf('\nRecommendations:\n');
fprintf('- Univariate GLM: 4-8mm (current setting is good)\n');
fprintf('- MVPA/Decoding: 0mm (no smoothing - use wa*.nii instead)\n');
fprintf('- Connectivity: 6-8mm\n');
fprintf('\nTo change FWHM, edit line 19: fwhm = [X X X];\n');
