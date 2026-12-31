function redraw()
    h_fig = gcf;
    % A window manager can resize the figure while the first frame is
    % being drawn. Reproject if the viewport changed during that frame.
    % Bound the retries so dragging the window cannot block the caller.
    drawnow nocallbacks
    for pass = 1:3
        viewport = getpixelposition(gca);
        update_list = h_fig.UserData;
        for i = 1:length(update_list)
            K = update_list{i};
            K.update();
        end
        drawnow nocallbacks
        if isequal(viewport,getpixelposition(gca))
            break
        end
    end
end
