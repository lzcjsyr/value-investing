import ConversationSharingProvider from './conversation-sharing.js';
import ResearchSchedules from './research-schedules.js';
import SubmissionProvider from './submission.js';
import type { ApplicationServiceProviderConstructor } from '@nocobase/app-server/application';

const serviceProviders: readonly ApplicationServiceProviderConstructor[] = [
  SubmissionProvider,
  ResearchSchedules,
  ConversationSharingProvider,
];

export default serviceProviders;
