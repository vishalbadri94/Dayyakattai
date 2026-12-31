{{flutter_js}}
{{flutter_build_config}}

const statusLabel = document.getElementById('startup-status');
const retry = document.getElementById('retry');
const waiting = setTimeout(() => {
  if (statusLabel) statusLabel.textContent = 'Still loading. Check your connection, or try again.';
  if (retry) retry.hidden = false;
}, 15000);

_flutter.loader.load({
  onEntrypointLoaded: async function(engineInitializer) {
    try {
      if (statusLabel) statusLabel.textContent = 'Preparing the game menu…';
      const appRunner = await engineInitializer.initializeEngine();
      await appRunner.runApp();
      clearTimeout(waiting);
      document.getElementById('startup')?.remove();
    } catch (error) {
      clearTimeout(waiting);
      if (statusLabel) statusLabel.textContent = 'The game could not open. Please try again.';
      if (retry) retry.hidden = false;
      console.error('Game startup failed', error);
    }
  }
});
