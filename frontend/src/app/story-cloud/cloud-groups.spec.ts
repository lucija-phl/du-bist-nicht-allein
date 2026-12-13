import { NO_ANSWER, buildClusters, dimensionValues, percent, groupsOf, sharedLinks, slug, storyOrder, subcategoryValues, valuesFromOptions } from './cloud-groups';
import { Options } from '../api';

const AGES = [
  { key: 'unter-14', label: 'Unter 14' },
  { key: '14-17', label: '14-17' },
  { key: '18-29', label: '18-29' },
];
const ids = (from: number, n: number) => Array.from({ length: n }, (_, i) => from + i);

describe('cloud-groups', () => {
  it('zeigt jede Auspraegung einzeln, auch sehr kleine, in fester Reihenfolge', () => {
    const values = new Map<number, string[]>();
    ids(1, 6).forEach((id) => values.set(id, ['18-29']));
    ids(10, 2).forEach((id) => values.set(id, ['14-17']));
    values.set(20, ['unter-14']);
    // 21..22 ohne Angabe
    const clusters = buildClusters([...ids(1, 6), ...ids(10, 2), 20, 21, 22], (id) => values.get(id) ?? [], AGES);
    expect(clusters.map((c) => [c.key, c.ids.length])).toEqual([
      ['unter-14', 1],
      ['14-17', 2],
      ['18-29', 6],
      [NO_ANSWER, 2],
    ]);
  });

  it('laesst Auspraegungen ohne Geschichten weg', () => {
    const clusters = buildClusters(ids(1, 3), () => ['18-29'], AGES);
    expect(clusters.map((c) => c.key)).toEqual(['18-29']);
  });

  it('legt eine Geschichte mit mehreren Werten in jedes passende Cluster', () => {
    const clusters = buildClusters(ids(1, 5), () => ['14-17', '18-29'], AGES);
    expect(clusters.map((c) => c.ids.length)).toEqual([5, 5]);
  });

  it('rechnet Anteile in ganzen Prozent', () => {
    expect(percent(46, 133)).toBe('35 %');
    expect(percent(1, 300)).toBe('<1 %');
    expect(percent(5, 5)).toBe('100 %');
    expect(percent(0, 0)).toBe('0 %');
  });

  it('baut eindeutige URL-Kuerzel', () => {
    expect(slug('<1 Monat')).toBe('unter-1-monat');
    expect(slug('>2 Jahre')).toBe('ueber-2-jahre');
    expect(slug('Doxxing & Identitätsmissbrauch')).toBe('doxxing-identitaetsmissbrauch');
    expect(valuesFromOptions([{ id: 1, name: 'A b' }, { id: 2, name: 'a-B' }]).map((v) => v.key)).toEqual(['a-b', 'a-b-2']);
  });

  it('beginnt den Zeitraum mit "dauert noch an"', () => {
    const options = { time_since: [{ id: 1, name: '<1 Woche' }] } as Options;
    expect(dimensionValues('zeitraum', options).map((v) => v.key)).toEqual(['dauert-noch-an', 'unter-1-woche']);
  });
});

describe('subcategoryValues', () => {
  const options = {
    categories: [
      { id: 1, name: 'Cybermobbing', description: '', subcategories: [{ id: 11, name: 'Beleidigung', description: '' }] },
      { id: 2, name: 'Sonstige', description: '', subcategories: [] },
    ],
  } as unknown as Options;

  it('lists subcategories with their parent and keeps a parent without subcategories itself', () => {
    expect(subcategoryValues(options)).toEqual([
      { key: 'beleidigung', label: 'Beleidigung', parent: 'Cybermobbing' },
      { key: 'sonstige', label: 'Sonstige', parent: 'Sonstige' },
    ]);
  });

  it('can be limited to some parents', () => {
    expect(subcategoryValues(options, new Set(['Sonstige'])).map((v) => v.label)).toEqual(['Sonstige']);
  });
});

describe('Verbindungen', () => {
  const c = (key: string, ids: number[]) => ({ key, label: key.toUpperCase(), members: [key], ids });
  const clusters = [c('a', [1, 2, 3, 4, 5, 6]), c('b', [1, 2, 3, 4, 5, 9]), c('c', [1, 2, 3, 4, 7])];

  it('links groups only from 5 shared stories on', () => {
    expect(sharedLinks(clusters)).toEqual([{ a: 'a', b: 'b', count: 5 }]);
    expect(sharedLinks(clusters, 4).length).toBe(3);
  });

  it('orders stories by group and lists the groups of a story', () => {
    expect(storyOrder(clusters)).toEqual([1, 2, 3, 4, 5, 6, 9, 7]);
    expect(groupsOf(5, clusters)).toEqual(['A', 'B']);
    expect(groupsOf(7, clusters)).toEqual(['C']);
  });
});
