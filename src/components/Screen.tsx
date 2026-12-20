import type { ReactNode } from 'react';
import { ScrollView, StyleSheet, Text, View } from 'react-native';

import { theme } from '../theme';

type ScreenProps = {
  title: string;
  children?: ReactNode;
};

export function Screen({ title, children }: ScreenProps) {
  return (
    <ScrollView style={styles.scroll} contentContainerStyle={styles.scrollContent}>
      <View style={styles.column}>
        <Text accessibilityRole="header" style={styles.title}>
          {title}
        </Text>
        {children}
      </View>
    </ScrollView>
  );
}

const styles = StyleSheet.create({
  scroll: { flex: 1, backgroundColor: theme.colors.bg },
  scrollContent: { alignItems: 'center', flexGrow: 1 },
  column: {
    width: '100%',
    maxWidth: theme.maxContentWidth,
    padding: theme.spacing(2),
    gap: theme.spacing(2),
  },
  title: { fontSize: 28, lineHeight: 36, fontWeight: '700', color: theme.colors.text },
});
