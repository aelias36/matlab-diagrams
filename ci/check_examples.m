function check_examples
% The robot is rendered first by check_graphics. Run each other script
% in a separate workspace so its variables cannot affect another example.
for name = ["2d","3d","stereo_sphere"]
    renderExample(name);
end
for name = ["robot","2d","3d","stereo_sphere"]
    file = "example_diagram_" + name + ".eps";
    eps = fileread(file);
    bounds = regexp(eps,'%%BoundingBox:\s+(-?\d+)\s+(-?\d+)\s+(-?\d+)\s+(-?\d+)','tokens','once');
    assert(startsWith(eps,'%!PS') && ~isempty(bounds),'Invalid EPS: %s',file);
    box = str2double(bounds);
    assert(all(box(3:4)>box(1:2)),'Empty EPS bounds: %s',file);
end
end

function renderExample(name)
switch name
    case "2d"
        example_diagram_2d
    case "3d"
        example_diagram_3d
    case "stereo_sphere"
        example_diagram_stereo_sphere
end
file = "example_diagram_" + name + ".png";
print(h_fig,char(file),'-dpng','-r144');
close(h_fig);
rgb = imread(file);
assert(nnz(any(rgb < 180,3)) > 100,'Blank example: %s',name);
end
