import { useLocalSearchParams } from 'expo-router';

import { Screen } from '../../../src/components/Screen';

export default function LessonScreen() {
  const { id } = useLocalSearchParams<{ id: string }>();
  return <Screen title={`Pelajaran ${id}`} />;
}
