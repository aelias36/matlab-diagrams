function redraw()
    h_fig = gcf;
    % Flush pending figure and axes layout before reading camera geometry.
    drawnow
    update_list = h_fig.UserData;
    for i = 1:length(update_list)
        K = update_list{i};
        K.update();
    end
    % Complete the graphics update before a caller exports the figure.
    drawnow
end    
