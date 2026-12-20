import { useLocalSearchParams } from 'expo-router';

import { Screen } from '../../src/components/Screen';

export default function ProjectScreen() {
  const { chapterId } = useLocalSearchParams<{ chapterId: string }>();
  return <Screen title={`Mini proyek ${chapterId}`} />;
}
