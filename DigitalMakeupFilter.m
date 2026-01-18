% =========================================================================
% Project: Digital Makeup Filter (No AI Toolboxes)
% Authors: [YASIN YILDIZ and SEYIT SOYDAŞ]
% Description: 
% This script detects skin regions using YCbCr color space thresholds, 
% identifies facial features based on geometric ratios, and applies 
% digital makeup (blush, eyeshadow) and filters (vignette).
% =========================================================================

clc; clear; close all;

%% --- 1. CONFIGURATION ---
conf.imageName      = 'input.jpg';       % Image to be processed (Enter file name here)
conf.butterflyImg   = 'buttterfly.png';    % Butterfly image
conf.blushIntensity = 0.2;               % Blush intensity (0.0 - 1.0)
conf.addVignette    = true;              % Should I add a vignette effect?
conf.addButterflies = true;              % Should a butterfly be added?

fprintf('--- System Started ---\n');

%% --- 2. IMAGE LOADING & PRE-PROCESSING ---
if ~isfile(conf.imageName)
    error('ERROR: Input image "%s" not found in the directory.', conf.imageName);
end

imgRaw = imread(conf.imageName);
I = im2double(imgRaw);

% Ensure the image is RGB (3 channels)
if size(I, 3) == 1
    I = cat(3, I, I, I); 
    imgRaw = cat(3, imgRaw, imgRaw, imgRaw); 
end

[rows, cols, ~] = size(I);
fprintf('>> Image loaded: %s [%dx%d]\n', conf.imageName, rows, cols);

%% --- 3. SKIN DETECTION (ALGORITHM: YCbCr Thresholding) ---
fprintf('>> Detecting skin regions...\n');

imgYCbCr = rgb2ycbcr(imgRaw);
Cb = imgYCbCr(:,:,2);
Cr = imgYCbCr(:,:,3);

% Standard Skin Tone Thresholds
skinMask = (Cb >= 77 & Cb <= 127) & (Cr >= 133 & Cr <= 173);

% Morphological Cleaning
skinMask = bwareaopen(skinMask, 500); % Remove small noise objects
skinMask = imfill(skinMask, 'holes'); % Fill holes inside the face

%% --- 4. FEATURE EXTRACTION (Geometric Ratios) ---
stats = regionprops(skinMask, 'BoundingBox', 'Area', 'Centroid');

if isempty(stats)
    warning('WARNING: No face detected! Skipping makeup application.');
    faceFound = false;
    I_final = I;
else
    faceFound = true;
    % Find the largest skin area (assuming it's the face)
    [~, idx] = max([stats.Area]);
    faceBox = stats(idx).BoundingBox; 
    
    fx = faceBox(1); fy = faceBox(2);
    fw = faceBox(3); fh = faceBox(4);
    
    fprintf('>> Face detected at position: [X:%.0f, Y:%.0f]\n', fx, fy);

    % -- Define Cheek Locations (Relative to Face Box) --
    cheekRadius = fw * 0.00015; 
    cheekL_x = fx + fw * 0.30; cheekL_y = fy + fh * 0.55;
    cheekR_x = fx + fw * 0.70; cheekR_y = fy + fh * 0.55;

    % -- Define Eye Shadow Locations --
    eyeShadow_y_start = round(fy + fh * 0.30);
    eyeShadow_y_end   = round(fy + fh * 0.45); 
    eyeShadow_x_start = round(fx + fw * 0.15);
    eyeShadow_x_end   = round(fx + fw * 0.85);
end

%% --- 5. MASK GENERATION & APPLICATION ---
I_final = I;

if faceFound
    [XX, YY] = meshgrid(1:cols, 1:rows);
    
    % Create Blush Masks (Gaussian Softened)
    maskL = ((XX - cheekL_x).^2 + (YY - cheekL_y).^2) <= cheekRadius^2;
    maskR = ((XX - cheekR_x).^2 + (YY - cheekR_y).^2) <= cheekRadius^2;
    blushMask = double(maskL) + double(maskR);
    blushMask = imgaussfilt(blushMask, fw * 0.1); % Soft blur
    
    % Create Eye Shadow Mask
    shadowMask = zeros(rows, cols);
    % Boundary checks to prevent index out of bounds
    y1 = max(1, eyeShadow_y_start); y2 = min(rows, eyeShadow_y_end);
    x1 = max(1, eyeShadow_x_start); x2 = min(cols, eyeShadow_x_end);
    shadowMask(y1:y2, x1:x2) = 1;
    shadowMask = imgaussfilt(shadowMask, fw * 0.05);

    % Apply Blush (Boost Red Channel)
    if max(blushMask(:)) > 0
        blushMask = blushMask / max(blushMask(:)); % Normalize
        I_final(:,:,1) = I_final(:,:,1) + (blushMask * conf.blushIntensity);
        I_final(:,:,2) = I_final(:,:,2) - (blushMask * conf.blushIntensity * 0.3);
        I_final(:,:,3) = I_final(:,:,3) - (blushMask * conf.blushIntensity * 0.3);
    end
    
    % Apply Eye Shadow (Darkening)
    if max(shadowMask(:)) > 0
        shadowMask = shadowMask / max(shadowMask(:));
        I_final = I_final .* repmat(1 - (shadowMask * 0.2), [1, 1, 3]);
    end
    fprintf('>> Makeup applied successfully.\n');
end

%% --- 6. POST-PROCESSING (Vignette) ---
if conf.addVignette
    fprintf('>> Applying Vignette filter...\n');
    [XX, YY] = meshgrid(1:cols, 1:rows);
    cx = cols/2; cy = rows/2;
    distMap = sqrt((XX-cx).^2 + (YY-cy).^2);
    maxDist = sqrt(cx^2 + cy^2);
    vignetteMap = 1 - 0.6 * (distMap/maxDist).^1.5;
    I_final = I_final .* repmat(vignetteMap, [1,1,3]);
end

%% --- 7. OVERLAY ASSETS (Butterflies - Both Sides) ---
if conf.addButterflies
    fprintf('>> Adding butterfly assets (Left & Right)...\n');
    se = strel('disk', 2);
    positions = {'left', 'right'}; 
    try
        [bImg, ~, bAlpha] = imread(conf.butterflyImg);
        bImg = im2double(bImg);
        if size(bImg, 3) == 1, bImg = cat(3, bImg, bImg, bImg); end
        
        if isempty(bAlpha)
            grayB = rgb2gray(bImg);
            mask = grayB < 0.90; 
            mask = imerode(mask, se);
            mask = imdilate(mask, se); 
            mask = imfill(mask, 'holes');
            bAlpha = imgaussfilt(double(mask), 1);
        else
            bAlpha = im2double(bAlpha);
        end
        
        if faceFound
            targetWidth = round(fw * 0.2);
        else
            targetWidth = round(cols * 0.15);
        end
        
        scaleFactor = targetWidth / size(bImg, 2);
        bImgRes = imresize(bImg, scaleFactor);
        bAlphaRes = imresize(bAlpha, scaleFactor);
        [bh, bw, ~] = size(bImgRes);
        
        for k = 1:length(positions)
            r_s = 20; 
            
            if strcmp(positions{k}, 'left')
                c_s = 20; 
            else
                c_s = cols - bw - 20; 
            end
            
            r_e = r_s + bh - 1; 
            c_e = c_s + bw - 1;
            
            if r_e <= rows && c_e <= cols
                bg = I_final(r_s:r_e, c_s:c_e, :);
                I_final(r_s:r_e, c_s:c_e, :) = bg .* (1 - bAlphaRes) + bImgRes .* bAlphaRes;
            end
        end
        
    catch ME
        warning('Butterfly overlay failed: %s', ME.message);
    end
end

I_final(I_final > 1) = 1; 
I_final(I_final < 0) = 0;

%% --- 8. VISUALIZATION ---
fprintf('>> Displaying results.\n');

figure('Name', 'Engineering Project: Image Processing', 'Color', 'w');

% 1. Original Image
subplot(1,3,1); 
imshow(imgRaw); 
title('Original Input', 'FontSize', 12);

% 2. Algorithm Insight (Skin Mask)
subplot(1,3,2); 
imshow(skinMask); 
title('Skin Detection (YCbCr)', 'FontSize', 12);

% 3. Final Result
subplot(1,3,3); 
imshow(I_final); 
title('Final Processed Output', 'FontSize', 12);

fprintf('--- Process Completed ---\n');