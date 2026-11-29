.pragma library

// The app's navigation uses Nucleo's official Glass collection as standalone
// Qt resources; tiny utility/brand marks remain inline, tintable SVG paths.
var nucleoPrefix = "$nucleo:";

function icon(inner, color, style) {
    var markup = String(inner || "");
    if (markup.indexOf(nucleoPrefix) === 0) {
        var name = markup.substring(nucleoPrefix.length);
        if (/^[a-z0-9-]+$/.test(name))
            return "qrc:/qt/qml/BSICustomizer/nucleo-glass/" + name + ".svg";
        return "";
    }

    var weight = style === "bold" ? "2.8" : "1.7";
    var cap = style === "line" ? "square" : "round";
    var filled = markup.indexOf("$C") >= 0;
    var svg = "<svg xmlns='http://www.w3.org/2000/svg' width='24' height='24' viewBox='0 0 24 24'"
            + (filled
               ? " fill='none' stroke='none'>"
               : " fill='none' stroke='" + color + "' stroke-width='" + weight + "' stroke-linecap='" + cap + "' stroke-linejoin='" + cap + "'>")
            + (filled ? markup.split("$C").join(color) : markup)
            + "</svg>";
    return "data:image/svg+xml," + encodeURIComponent(svg);
}

var dashboard = "$nucleo:grid";
var theme = "$nucleo:color-palette";
var images = "$nucleo:image";
var fps = "$nucleo:gauge";
var integrity = "$nucleo:circle-check";
var boot = "$nucleo:video";
var extras = "$nucleo:sliders-vertical";
var debloat = "$nucleo:storage";
var appearance = theme;
var settings = "$nucleo:gear";
var about = "$nucleo:circle-info";
var refresh = "$nucleo:refresh";
var presence = "$nucleo:help-chat";
var animated = "$nucleo:sparkle";
var workspace = "$nucleo:wrench-screwdriver";
var backup = "$nucleo:box-archive";
var addons = "$nucleo:app-stack";
var patcher = "$nucleo:code-editor";

// YouTube logo (lucide 'youtube'): rounded TV shape + play triangle.
var youtube = "<path d='M2.5 17a24.12 24.12 0 0 1 0-10 2 2 0 0 1 1.4-1.4 49.56 49.56 0 0 1 16.2 0A2 2 0 0 1 21.5 7a24.12 24.12 0 0 1 0 10 2 2 0 0 1-1.4 1.4 49.55 49.55 0 0 1-16.2 0A2 2 0 0 1 2.5 17'/>"
            + "<path d='m10 15 5-3-5-3z'/>";

var github = "<path d='M9 19c-5 1.5-5-2.5-7-3m14 6v-3.87a3.37 3.37 0 0 0-.94-2.61c3.14-.35 6.44-1.54 6.44-7A5.44 5.44 0 0 0 20 4.77 5.07 5.07 0 0 0 19.91 1S18.73.65 16 2.48a13.38 13.38 0 0 0-7 0C6.27.65 5.09 1 5.09 1A5.07 5.07 0 0 0 5 4.77a5.44 5.44 0 0 0-1.5 3.78c0 5.42 3.3 6.61 6.44 7A3.37 3.37 0 0 0 9 18.13V22'/>";

// Generic chain link for custom About buttons (lucide "link").
var link = "<path d='M10 13a5 5 0 0 0 7.54.54l3-3a5 5 0 0 0-7.07-7.07l-1.72 1.71'/>"
         + "<path d='M14 11a5 5 0 0 0-7.54-.54l-3 3a5 5 0 0 0 7.07 7.07l1.71-1.71'/>";

// Discord logo (official brand mark). Solid fill uses the $C tint placeholder.
// Native viewBox is 127.14 x 96.36; scaled to 21 units wide and centered.
var discord = "<path fill='$C' fill-rule='evenodd' transform='translate(1.5 4.04) scale(0.1652)'"
            + " d='M107.7,8.07A105.15,105.15,0,0,0,81.47,0a72.06,72.06,0,0,0-3.36,6.83A97.68,97.68,0,0,0,49,6.83,72.37,72.37,0,0,0,45.64,0,105.89,105.89,0,0,0,19.39,8.09C2.79,32.65-1.71,56.6.54,80.21h0A105.73,105.73,0,0,0,32.71,96.36,77.7,77.7,0,0,0,39.6,85.25a68.42,68.42,0,0,1-10.85-5.18c.91-.66,1.8-1.34,2.66-2a75.57,75.57,0,0,0,64.32,0c.87.71,1.76,1.39,2.66,2a68.68,68.68,0,0,1-10.87,5.19,77,77,0,0,0,6.89,11.1A105.25,105.25,0,0,0,126.6,80.22h0C129.24,52.84,122.09,29.11,107.7,8.07ZM42.45,65.69C36.18,65.69,31,60,31,53s5-12.85,11.43-12.85S54,46,53.89,53,48.84,65.69,42.45,65.69Zm42.24,0C78.41,65.69,73.25,60,73.25,53s5-12.85,11.44-12.85S96.23,46,96.12,53,91.08,65.69,84.75,65.69Z'/>";
