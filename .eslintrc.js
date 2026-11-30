module.exports = {
  root: true,
  extends: ['custom'],
  rules: {
    'no-param-reassign': ['error', { props: false }], // Autorise la modification des propriétés (utilisé pour le changement du DOM)
  }
}
