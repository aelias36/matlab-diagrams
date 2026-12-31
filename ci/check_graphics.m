function check_graphics
% Run in a fresh MATLAB session. diagrams.setup resets figure 10.
root = fileparts(fileparts(mfilename('fullpath')));
addpath(root, fullfile(root,'examples'));
out = fullfile(root,'graphics-results');
if ~isfolder(out)
    mkdir(out);
end
previous = cd(out);
restoreFolder = onCleanup(@() cd(previous));
fprintf('MATLAB %s (%s)\n',version,computer);

% The unmodified example saves its own EPS in the working directory.
example_diagram_robot
capture(h_fig,'robot-initial');
drawnow;
diagrams.redraw();
drawnow;
capture(h_fig,'robot-redrawn');
diagrams.save(h_fig,'robot-redrawn','./');
close(h_fig);

% Native blue rings and red figure annotations share the same 3-D points.
% Check both halves independently so opposite errors cannot cancel.
f = diagrams.setup();
view(30,20);
hold on
axis([-1 1 -1 1 -1 1]);
for z = [-0.85 0.85]
    plot3(0,0,z,'bo','MarkerSize',20,'LineWidth',2);
    diagrams.dot([0;0;z],'Color',[1 0 0],'MarkerSize',3);
end
hold off
diagrams.redraw();
capture(f,'probe-initial');
drawnow;
diagrams.redraw();
drawnow;
capture(f,'probe-redrawn');
close(f);

initial = measure('probe-initial.png');
redrawn = measure('probe-redrawn.png');
results = table(["initial";"redrawn"],[initial(1);redrawn(1)], ...
    [initial(2);redrawn(2)],'VariableNames',{'Stage','TopPx','BottomPx'});
disp(results);
writetable(results,'alignment.csv');
% A provisional tolerance at 144 dpi, allowing for rasterization.
assert(all([initial redrawn] <= 3), ...
    'Overlay offset exceeds 3 px or a marker is missing. Inspect the PNGs.');
end

function capture(fig,stem)
ax = fig.CurrentAxes;
fprintf('%s: style=%s, figure (px)=%s, axes (px)=%s, projection=%s\n', ...
    stem,fig.WindowStyle,mat2str(fig.Position), ...
    mat2str(getpixelposition(ax)),ax.Projection);
print(fig,[stem '.png'],'-dpng','-r144');
end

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
