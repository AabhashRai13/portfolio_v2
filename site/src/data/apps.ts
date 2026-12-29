import type { ImageMetadata } from 'astro';

import babeGetThis from '../images/projects/babe_get_this_icon.png';
import fightOn from '../images/projects/fom_icon.png';
import humanityInclusion from '../images/projects/hi_eo_icon.png';
import idpoor from '../images/projects/public_idpoor_icon.png';
import lokantar from '../images/projects/lokantar_icon.png';
import cardiacCentre from '../images/projects/ncc_icon.png';
import ourRights from '../images/projects/our_rights_icon.png';
import pomelo from '../images/projects/pom_icon.png';
import sadaqa from '../images/projects/sadaqa_icon.png';

export interface App {
  name: string;
  about: string;
  icon: ImageMetadata;
  /** Its case study here, or its page in a store. */
  address: string;
}

/** Built end to end by me, strongest first. */
export const ownApps: App[] = [
  { name: 'Babe, Get This', about: 'Shared shopping list for couples.', icon: babeGetThis, address: '/work/babe-get-this' },
  { name: 'Sadaqa', about: 'Donation and ticketing app for a charity.', icon: sadaqa, address: '/work/sadaqa' },
  { name: 'Public IDPoor', about: 'Government social-support app in Cambodia.', icon: idpoor, address: '/work/idpoor' },
];

/** Built with a team. */
export const teamApps: App[] = [
  { name: 'Humanity & Inclusion EO', about: 'Explosive-ordnance guide for field teams.', icon: humanityInclusion, address: 'https://apps.apple.com/au/app/hi-eo/id1672194507' },
  { name: 'National Cardiac Centre', about: 'Connects heart patients with their doctors.', icon: cardiacCentre, address: 'https://play.google.com/store/apps/details?id=org.prixa.ncc' },
  { name: 'Our Rights', about: 'Labour-law guide for workers in Cambodia.', icon: ourRights, address: 'https://play.google.com/store/apps/details?id=com.pegotec.ourrights' },
  { name: 'Fight On Mentality', about: 'Mindset coaching app.', icon: fightOn, address: 'https://apps.apple.com/np/app/fight-on-mentality/id1643569350' },
  { name: 'Pomelo HRM', about: 'HR app for teams and attendance.', icon: pomelo, address: 'https://play.google.com/store/apps/details?id=org.pomeloHrmApp' },
  { name: 'Lokantar', about: 'Local news app.', icon: lokantar, address: 'https://play.google.com/store/apps/details?id=org.prixa.lokaantar' },
];
