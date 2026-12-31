function check_mixed_scene
% Exercise the entire public diagrams package on one shared axes. A robot
% scans a sphere on a rotary table. All geometry is in the same world frame.
f = diagrams.setup([4.5 3.25]);
cleanup = onCleanup(@() close(f));
ax = gca;
hold(ax,'on');
axis(ax,[-1.25 6.35 -2 1.7 -0.45 4.95]);
view(ax,-18,22);
x = [1;0;0];
y = [0;1;0];
z = [0;0;1];
base = 4.6*x;
center = base + 1.45*z;
tool = base + 3.45*z;
gray = [0.48 0.53 0.58];

% Three revolute joints followed by a prismatic scanner slide. The two
% pitch rotations cancel, placing the tool directly above the table.
kin.H = [z y y -z];
kin.P = [0.5*z 2.55*z 2*x (4.6-sqrt(3))*x -0.42*z];
kin.joint_type = [0 0 0 1];
q = [0 -pi/6 pi/6 0.18];
% Positional options: scale, arrow size, joint half length and radius,
% five arrow/label switches, joint dots, base frame and tool frame.
diagrams.robot_plot(kin,q,false,0.6,0.24,0.16, ...
    false,false,false,false,false,true,false,false);
dots = f.UserData(cellfun(@(o) isa(o,'diagrams.dot'),f.UserData));
assert(numel(dots)==5 && norm(dots{end}.loc-tool)<1e-10, ...
    'The mixed-joint robot did not reach the expected tool position.');
% Reserve two colors for an independent pixel check. The robot supplies
% the magenta annotation. MATLAB projects the cyan reference ring.
set(dots{end}.an,'Color',[0.9 0 0.8],'FaceColor',[0.9 0 0.8]);
plot3(ax,tool(1),tool(2),tool(3),'o','Color',[0 0.72 0.85], ...
    'MarkerSize',17,'LineWidth',1.6);
diagrams.text(tool+0.14*x,'$T$','align','<v','FontSize',15);
diagrams.angle_arc(0.82*x+3.05*z,-y,3.05*z,pi/6);
diagrams.line(3.05*z,x+3.05*z,LineStyle='--',Color=gray);
diagrams.text(1.06*x+3.26*z,'$q_2$','align','<','FontSize',14);

% Bench, spindle and graduated turntable.
diagrams.plane(2.3*x,z,x,[3.8 1.5 3.35 1.5],'Color',gray);
diagrams.cylinder(0.12*z,z,0.12,0.48);
hub = diagrams.cylinder(base+0.08*z,z,0.08,0.62);
tableTop = diagrams.cylinder(base+0.36*z,z,0.09,1.28);
diagrams.cylinder_line(hub,tableTop,LineWidth=5,Color=diagrams.colors.blue);
rim = base+0.45*z;
diagrams.circle(rim,z,1.05,'Color',gray,'LineWidth',0.8);
for j = 0:47
    radial = diagrams.rot(z,j*pi/24)*x;
    major = mod(j,4)==0;
    diagrams.line(rim+(1.18-0.1*major)*radial,rim+1.25*radial, ...
        Color=gray,LineWidth=0.7+major,Marker='none');
end
diagrams.arc(rim-1.42*x,z,rim,pi/2,'Color',diagrams.colors.blue,'LineWidth',2);
diagrams.angle_arc(rim-1.55*x,z,rim,pi/2);

% Surface grid with separate camera-dependent visible and hidden arcs.
diagrams.sphere(center,1);
for j = 0:7
    gridCircle(center,center,diagrams.rot(z,j*pi/8)*x,1);
end
for h = -0.75:0.25:0.75
    gridCircle(center,center+h*z,z,sqrt(1-h^2));
end
% Cone and sampled footprint intersect the unit sphere at height 0.6.
scan = center+0.6*z;
diagrams.cone(tool,scan+0.8*x-tool,-z);
for j = 0:31
    point = scan+0.8*diagrams.rot(z,j*pi/16)*x;
    diagrams.dot(point,MarkerSize=1.9,Color=diagrams.colors.red);
    if mod(j,8)==0
        diagrams.line(tool,point,LineStyle=':',LineWidth=0.8,Color=gray);
    end
end

% Datum axes and a two-ended dimension arrow along the front edge.
datum = -0.7*x-1.05*y;
diagrams.arrow(datum,datum+0.8*x,Color=diagrams.colors.blue);
diagrams.arrow(datum,datum+0.8*z,Color=diagrams.colors.dark_green);
diagrams.perpendicular_mark(datum,x,z,width=0.16);
front = -1.8*y;
diagrams.arrow(front,front+base,TailStyle="vback2",LineWidth=1);
diagrams.text(front+base/2,'$L$','align','^','FontSize',15);
hold(ax,'off');

% Keep the same handles through projection switches, resizes and a return
% to the starting pose. A redraw must neither leak objects nor lose layers.
names = ["scan";"rotated";"orthographic";"return"];
views = [-18 22; 35 31; -30 16; -18 22];
sizes = [864 624; 640 600; 760 480; 864 624];
registry = f.UserData;
lines = findall(ax,'Type','line');
fprintf('Scanner: %d registered objects and %d lines\n',numel(registry),numel(lines));
assert(numel(registry)>=70 && numel(lines)>=100,'Incomplete scanner scene.');
gaps = zeros(size(names));
for k = 1:numel(names)
    f.Position = [30 35 sizes(k,:)];
    view(ax,views(k,:));
    camproj(ax,'perspective');
    if names(k)=="orthographic"
        camproj(ax,'orthographic');
    end
    diagrams.redraw();
    diagrams.redraw();
    assert(isequal(registry,f.UserData) && all(isgraphics(lines)) && ...
        numel(findall(ax,'Type','line'))==numel(lines),'Redraw changed the object set.');
    for j = 1:numel(lines)
        xyz = [lines(j).XData(:);lines(j).YData(:);lines(j).ZData(:)];
        assert(isreal(xyz) && all(isfinite(xyz)),'Invalid scanner geometry.');
    end
    stem = "stress-" + names(k);
    file = stem + ".png";
    print(f,char(file),'-dpng','-r144');
    if k==1
        diagrams.save(f,stem,"./");
    end
    gaps(k) = toolOffset(file);
end
report = table(names,gaps,'VariableNames',{'Pose','ToolOffsetPx'});
disp(report);
writetable(report,'stress.csv');
assert(all(gaps<=3),'Scanner tool annotation moved away from the reference ring.');
end

function gridCircle(center,p,normal,radius)
diagrams.sphere_arc(p,normal,radius,center,1,false, ...
    'Color',diagrams.colors.dark_green,'LineWidth',0.85);
diagrams.sphere_arc(p,normal,radius,center,1,true, ...
    'Color',[0.68 0.76 0.71],'LineStyle','--','LineWidth',0.5);
end

function gap = toolOffset(file)
rgb = imread(file);
r = rgb(:,:,1);
g = rgb(:,:,2);
b = rgb(:,:,3);
[yd,xd] = find(r>185 & g<65 & b>150);
[yr,xr] = find(r<55 & g>145 & b>170);
assert(numel(xd)>20 && numel(xr)>40,'Missing scanner dot or reference ring.');
% The thick robot link terminates at the ring center and can obscure
% part of the native marker in a mixed scene. A centroid of the visible
% ring pixels is therefore not necessarily the center of the marker.
% Fit the circle to its visible circumference instead.
xr = double(xr);
yr = double(yr);
origin = [mean(xr) mean(yr)];
u = xr-origin(1);
v = yr-origin(2);
A = [2*u 2*v ones(size(u))];
assert(rank(A)==3,'Degenerate scanner reference ring.');
c = A\(u.^2+v.^2);
ringCenter = origin+c(1:2).';
radii = hypot(xr-ringCenter(1),yr-ringCenter(2));
assert(std(radii)<2.5,'Scanner reference pixels do not form a ring.');
angles = atan2(yr-ringCenter(2),xr-ringCenter(1));
assert(numel(unique(floor((angles+pi)/(pi/4))))>=6, ...
    'Insufficient visible scanner reference circumference.');
gap = hypot(mean(xd)-ringCenter(1),mean(yd)-ringCenter(2));
end
