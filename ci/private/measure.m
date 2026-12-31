function offsets = measure(file)
rgb = double(imread(file));
red = rgb(:,:,1) > 160 & rgb(:,:,2) < 100 & rgb(:,:,3) < 100;
blue = rgb(:,:,3) > 160 & rgb(:,:,2) < 100 & rgb(:,:,1) < 100;
mid = floor(size(red,1)/2);
halves = {1:mid,mid+1:size(red,1)};
offsets = [NaN NaN];
for k = 1:2
    [yr,xr] = find(red(halves{k},:));
    [yb,xb] = find(blue(halves{k},:));
    offsets(k) = hypot(mean(xr)-mean(xb),mean(yr)-mean(yb));
end
end
