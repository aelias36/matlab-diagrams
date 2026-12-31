function check_views
% Compare rendered annotations with independent native graphics markers.
formats = {"IEEE","sagepub","sagepub_half","els_half",[3 2]};
cases = ["perspective";"orthographic";"oblique";"planar";"manual"];
errors = zeros(numel(cases),2);
for i = 1:numel(cases)
    f = diagrams.setup(formats{i});
    hold on
    axis([-1 1 -1 1 -1 1]);
    p = [0.25;0.15;0.65];
    switch cases(i)
        case "perspective"
            view(55,15);
        case "orthographic"
            view(-63,34);
            camproj('orthographic');
        case "oblique"
            view(125,-25);
        case "planar"
            view(2);
            camproj('orthographic');
            p = [0.35;0.55;0];
        case "manual"
            view(30,20);
            shift = [0.09 -0.06 0.04];
            eyePosition = campos;
            camtarget(camtarget + shift);
            campos(eyePosition + shift);
            camzoom(1.1);
    end
    for point = [-p p]
        plot3(point(1),point(2),point(3),'bo','MarkerSize',20,'LineWidth',2);
        diagrams.dot(point,'Color',[1 0 0],'Is2D',cases(i)=="planar");
    end
    file = "view-" + cases(i) + ".png";
    diagrams.redraw();
    print(f,char(file),'-dpng','-r144');
    close(f);
    errors(i,:) = measure(file);
end
report = table(cases,errors(:,1),errors(:,2),'VariableNames',{'View','TopPx','BottomPx'});
disp(report);
writetable(report,'views.csv');
checkArrows
assert(all(errors(:) <= 3),'Camera or 2D alignment failed. See views.csv.');
end

function checkArrows
f = diagrams.setup([3 2]);
hold on
axis([-1 1 -1 1 -1 1]);
view(2);
camproj('orthographic');
for y = [0.45 -0.45]
    plot3([-0.65 0.65],[y y],[0 0],'bo','MarkerSize',26,'LineWidth',2);
    tail = "none";
    if y < 0
        tail = "vback2";
    end
    diagrams.arrow([-0.65;y;0],[0.65;y;0],TailStyle=tail,Color=[0 0.7 0]);
end
diagrams.redraw();
print(f,'arrows.png','-dpng','-r144');
rgb = imread('arrows.png');
blue = rgb(:,:,3)>160 & rgb(:,:,2)<100 & rgb(:,:,1)<100;
green = rgb(:,:,2)>120 & rgb(:,:,1)<100 & rgb(:,:,3)<100;
% Ring centers locate the intended endpoints. The shaft alone is thin,
% while a visible arrowhead must widen in the last 20 pixels.
[h,w] = size(blue);
for row = 1:2
    for col = 1:2
        rows = floor((row-1)*h/2)+1:floor(row*h/2);
        cols = floor((col-1)*w/2)+1:floor(col*w/2);
        [yb,xb] = find(blue(rows,cols));
        [yg,xg] = find(green(rows,cols));
        assert(~isempty(xb) && ~isempty(xg),'Missing arrow or reference ring.');
        if col == 1
            edge = min(xg);
        else
            edge = max(xg);
        end
        tipY = mean(yg(abs(xg-edge)<=2));
        gap = hypot(edge-mean(xb),tipY-mean(yb));
        near = yg(abs(xg-edge)<=20);
        hasHead = max(near)-min(near)>8;
        fprintf('Arrow %d end %d: %.2f px, head=%d\n',row,col,gap,hasHead);
        assert(gap<=3 && hasHead==(row==2 || col==2),'Arrow endpoint mismatch.');
    end
end

% Coincident, end-on and shorter-than-head arrows must have a finite,
% non-reversed shaft even after a second redraw.
for endpoint = [zeros(3,1) [0;0;0.5] [0.001;0;0]]
    a = diagrams.arrow(zeros(3,1),endpoint,TailStyle="vback2");
    diagrams.redraw();
    diagrams.redraw();
    line = [a.h_line.XData; a.h_line.YData; a.h_line.ZData];
    assert(all(isfinite(line(:))) && all(line(:)>=0) && ...
        all(line(:,1)<=line(:,2)) && all(line(:,2)<=endpoint), ...
        'Invalid shaft for a collapsed or very short arrow.');
end
close(f);
end
