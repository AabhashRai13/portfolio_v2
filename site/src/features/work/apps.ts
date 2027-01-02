import type { ImageMetadata } from 'astro';

import babeGetThis from '../../assets/images/projects/babe_get_this_icon.png';
import babeGetThisScreen from '../../assets/images/projects/babe_get_this_screen.png';
import fightOn from '../../assets/images/projects/fom_icon.png';
import humanityInclusion from '../../assets/images/projects/hi_eo_icon.png';
import idpoor from '../../assets/images/projects/public_idpoor_icon.png';
import idpoorScreen from '../../assets/images/projects/idpoor_screen.png';
import lokantar from '../../assets/images/projects/lokantar_icon.png';
import cardiacCentre from '../../assets/images/projects/ncc_icon.png';
import ourRights from '../../assets/images/projects/our_rights_icon.png';
import pomelo from '../../assets/images/projects/pom_icon.png';
import sadaqa from '../../assets/images/projects/sadaqa_icon.png';
import sadaqaScreen from '../../assets/images/projects/sadaqa_screen.png';

interface App {
  name: string;
  about: string;
  icon: ImageMetadata;
}

interface Store {
  name: string;
  address: string;
}

export interface FeaturedApp extends App {
  id: string;
  /** The author of an app owns it. One made for somebody else has a contributor. */
  role: 'author' | 'contributor';
  madeWith: string[];
  systems: string[];
  stores: Store[];
  screen: ImageMetadata;
  /** Its own colour, and one dark enough for small white words. */
  colour: string;
  room: string;
}

export interface TeamApp extends App {
  address: string;
}

const googlePlay = (id: string) => `https://play.google.com/store/apps/details?id=${id}`;

/** Built end to end by me, strongest first. */
export const featuredApps: FeaturedApp[] = [
  {
    id: 'babe-get-this',
    name: 'Babe, Get This',
    about: 'Shared shopping list for couples.',
    role: 'author',
    madeWith: ['Kotlin', 'Jetpack Compose', 'Room', 'Supabase'],
    systems: ['Android'],
    stores: [{ name: 'Google Play', address: googlePlay('com.babegetthis.android') }],
    icon: babeGetThis,
    screen: babeGetThisScreen,
    colour: '#5F7783',
    room: '#4B616C',
  },
  {
    id: 'sadaqa',
    name: 'Sadaqa',
    about: 'Donation and ticketing app for a charity.',
    role: 'contributor',
    madeWith: ['Flutter', 'BLoC', 'Stripe', 'Firebase'],
    systems: ['iOS', 'Android'],
    stores: [
      { name: 'App Store', address: 'https://apps.apple.com/us/app/sadaqa/id6474403245' },
      { name: 'Google Play', address: googlePlay('org.sadaqa.sadaqa') },
    ],
    icon: sadaqa,
    screen: sadaqaScreen,
    colour: '#049749',
    room: '#04713A',
  },
  {
    id: 'idpoor',
    name: 'Public IDPoor',
    about: 'Government social-support app in Cambodia.',
    role: 'contributor',
    madeWith: ['Flutter', 'BLoC'],
    systems: [],
    stores: [],
    icon: idpoor,
    screen: idpoorScreen,
    colour: '#193DB5',
    room: '#193DB5',
  },
];

export const teamApps: TeamApp[] = [
  { name: 'Humanity & Inclusion EO', about: 'Explosive-ordnance guide for field teams.', icon: humanityInclusion, address: 'https://apps.apple.com/au/app/hi-eo/id1672194507' },
  { name: 'National Cardiac Centre', about: 'Connects heart patients with their doctors.', icon: cardiacCentre, address: googlePlay('org.prixa.ncc') },
  { name: 'Our Rights', about: 'Labour-law guide for workers in Cambodia.', icon: ourRights, address: googlePlay('com.pegotec.ourrights') },
  { name: 'Fight On Mentality', about: 'Mindset coaching app.', icon: fightOn, address: 'https://apps.apple.com/np/app/fight-on-mentality/id1643569350' },
  { name: 'Pomelo HRM', about: 'HR app for teams and attendance.', icon: pomelo, address: googlePlay('org.pomeloHrmApp') },
  { name: 'Lokantar', about: 'Local news app.', icon: lokantar, address: googlePlay('org.prixa.lokaantar') },
];
