import { recordClicks, startAnalytics } from '../analytics';
import { removeOldServiceWorkers } from './old-service-workers';
import { offerThemes } from './theme-button';

offerThemes();
recordClicks();
startAnalytics();
void removeOldServiceWorkers();
