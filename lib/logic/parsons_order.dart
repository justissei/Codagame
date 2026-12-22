/// A copy of [answer] with [item] at [slot], moving it if already there.
///
/// [slot] counts the gaps of [answer] as it is now, from 0 to its length.
List<T> placeAt<T>(List<T> answer, T item, int slot) {
  final out = [...answer];
  final old = out.indexOf(item);
  if (old >= 0) {
    out.removeAt(old);
    if (old < slot) slot--;
  }
  return out..insert(slot, item);
}
