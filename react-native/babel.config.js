// The online route mode's settings and the map viewer, read from the environment the bundler runs
// in and written into the bundle, so they're never in a committed file. Only these names are inlined.
// Start the bundler with --reset-cache after changing them.
const atlasSettings = ['ATLAS_BASE_URL', 'ATLAS_API_KEY', 'ATLAS_VIEWER'];

function inlineAtlasSettings({ types: t }) {
  return {
    visitor: {
      MemberExpression(path) {
        const { property, computed } = path.node;
        if (!computed && t.isIdentifier(property) && atlasSettings.includes(property.name) && path.get('object').matchesPattern('process.env'))
          path.replaceWith(t.valueToNode(process.env[property.name] || undefined));
      },
    },
  };
}

module.exports = {
  presets: ['module:@react-native/babel-preset'],
  plugins: [inlineAtlasSettings],
};
