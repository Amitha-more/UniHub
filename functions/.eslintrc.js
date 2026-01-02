module.exports = {
  env: {
    es6: true,
    node: true,
  },
  parserOptions: {
    "ecmaVersion": 2020, // Updated to support optional chaining
  },
  extends: [
    "eslint:recommended",
    "google",
  ],
  rules: {
    "no-restricted-globals": ["error", "name", "length"],
    "prefer-arrow-callback": "error",
    "quotes": "off", // Disabled - allow both single and double quotes
    "max-len": ["error", { "code": 150 }], // Increased to 150
    "object-curly-spacing": "off", // Disabled - allow any spacing
    "require-jsdoc": "off", // Disable JSDoc requirement
    "indent": "off", // Disabled - allow flexible indentation
  },
  overrides: [
    {
      files: ["**/*.spec.*"],
      env: {
        mocha: true,
      },
      rules: {},
    },
  ],
  globals: {},
};
