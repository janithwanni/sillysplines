HTMLWidgets.widget({
  name: "sillysplines",

  type: "output",

  factory: function (el, width, height) {
    let instance = null;

    return {
      renderValue: function (x) {
        // Re-renders (e.g. from Shiny) replace the existing widget
        if (instance) {
          instance.destroy();
          el.innerHTML = "";
        }
        instance = sillysplines(el, x.props);
      },

      resize: function (width, height) {
        // The SVG scales with its container via viewBox, nothing to do
      },
    };
  },
});
