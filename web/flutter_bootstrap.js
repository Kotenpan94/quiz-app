{{flutter_js}}
{{flutter_build_config}}

// Run the app inside the phone frame instead of taking over the whole page.
_flutter.loader.load({
  onEntrypointLoaded: async (engineInitializer) => {
    const appRunner = await engineInitializer.initializeEngine({
      hostElement: document.querySelector('#app'),
    });
    await appRunner.runApp();
    document.querySelector('#loading')?.remove();
  },
});
