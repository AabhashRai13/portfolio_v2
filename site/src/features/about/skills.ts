import {
  siAndroid,
  siApple,
  siApplepay,
  siFirebase,
  siFlutter,
  siGooglepay,
  siJetpackcompose,
  siKotlin,
  siNodedotjs,
  siStripe,
} from 'simple-icons';

const flask = 'M9 2v2h1v5.2L3.6 19a2 2 0 0 0 1.7 3h13.4a2 2 0 0 0 1.7-3L14 9.2V4h1V2H9Zm3 7.8L15.900 15.500H8.100L12 9.800Z';
const branch = 'M6 2a3 3 0 0 0-1 5.830v8.340a3 3 0 1 0 2 0V13.500c1.200 1 2.800 1.500 5 1.500 3.600 0 5.600-1.700 5.900-5.100A3 3 0 1 0 15.900 10c-.200 2-1.200 3-3.900 3-3.300 0-4.700-1.300-5-3.500V7.830A3 3 0 0 0 6 2Z';

export const skills = [
  { name: 'iOS', path: siApple.path },
  { name: 'Android', path: siAndroid.path },
  { name: 'Kotlin', path: siKotlin.path },
  { name: 'Jetpack Compose', path: siJetpackcompose.path },
  { name: 'Flutter', path: siFlutter.path },
  { name: 'Firebase', path: siFirebase.path },
  { name: 'Stripe', path: siStripe.path },
  { name: 'Apple Pay', path: siApplepay.path },
  { name: 'Google Pay', path: siGooglepay.path },
  { name: 'Node.js', path: siNodedotjs.path },
  { name: 'Testing', path: flask },
  { name: 'CI/CD', path: branch },
];
