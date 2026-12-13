/**
 * Gruppierung der Wolke: Dimensionen, Cluster und Prozentanzeige.
 * Reine Funktionen ohne Angular, damit sie leicht zu testen sind.
 */

import { Options } from '../api';
import { CLOUD_CATEGORIES } from '../story-data';

/** Dimensionen, nach denen gruppiert werden kann (Wert = Kuerzel in der URL) */
export type DimKey = 'gewaltform' | 'unterkategorie' | 'alter' | 'geschlecht' | 'plattform' | 'beziehung' | 'zeitraum';
/** Gruppierung auf Ebene 2: zusaetzlich "keine" */
export type Group2Key = DimKey | 'keine';

export const DIMENSIONS: { key: DimKey; label: string }[] = [
  { key: 'gewaltform', label: 'Gewaltform' },
  { key: 'unterkategorie', label: 'Unterkategorie' },
  { key: 'alter', label: 'Alter' },
  { key: 'geschlecht', label: 'Geschlecht' },
  { key: 'plattform', label: 'Plattform' },
  { key: 'beziehung', label: 'Beziehung zu Täter*innen' },
  { key: 'zeitraum', label: 'Zeitraum' },
];

/** Dimensionen, in denen eine Geschichte mehrere Werte haben kann */
export const MULTI_VALUE: ReadonlySet<DimKey> = new Set<DimKey>(['gewaltform', 'unterkategorie', 'plattform']);

/** Dimensionen, deren Werte schon in den Wolken-Punkten stecken (keine weiteren Anfragen) */
export const LOCAL_DIMS: ReadonlySet<DimKey> = new Set<DimKey>(['gewaltform', 'unterkategorie']);

export const NO_ANSWER = 'keine-angabe';

/** Eine Auspraegung einer Dimension, z. B. Alter "14-17" */
export interface DimValue {
  /** Kuerzel fuer URL und als Schluessel */
  key: string;
  label: string;
}

/** Text fuer die URL: klein, ohne Umlaute und Sonderzeichen ("<1 Monat" -> "unter-1-monat") */
export function slug(text: string): string {
  return text
    .toLowerCase()
    .replace(/</g, ' unter ')
    .replace(/>/g, ' ueber ')
    .replace(/ä/g, 'ae')
    .replace(/ö/g, 'oe')
    .replace(/ü/g, 'ue')
    .replace(/ß/g, 'ss')
    .replace(/[^a-z0-9]+/g, '-')
    .replace(/^-+|-+$/g, '');
}

/** Auspraegungen aus /options mit eindeutigen Kuerzeln (bei Gleichstand wird die id angehaengt) */
export function valuesFromOptions(list: { id: number; name: string }[]): (DimValue & { id: number })[] {
  const seen = new Set<string>();
  return list.map((o) => {
    let key = slug(o.name) || String(o.id);
    if (seen.has(key)) key = `${key}-${o.id}`;
    seen.add(key);
    return { id: o.id, key, label: o.name };
  });
}

export const CATEGORY_VALUES: DimValue[] = CLOUD_CATEGORIES.map((c) => ({ key: slug(c.name), label: c.name }));

/** Kuerzel einer Gewaltform aus ihrem Namen */
export function categoryKey(name: string): string {
  return slug(name);
}

export const ONGOING_VALUE: DimValue = { key: 'dauert-noch-an', label: 'dauert noch an' };

/** Unterkategorie mit dem Namen ihrer Oberkategorie (bestimmt die Punktfarbe) */
export interface SubcategoryValue extends DimValue {
  parent: string;
}

/**
 * Unterkategorien aus /options, nach Oberkategorie geordnet. Eine Oberkategorie ohne Unterkategorien
 * ("Sonstige") steht selbst in der Liste, damit ihre Geschichten nicht unter "keine Angabe" fallen.
 * parents: nur Unterkategorien dieser Oberkategorien (Ebene 2 einer Gewaltform).
 */
export function subcategoryValues(options: Options | null, parents?: ReadonlySet<string>): SubcategoryValue[] {
  if (!options) return [];
  const seen = new Set<string>();
  const result: SubcategoryValue[] = [];
  for (const group of options.categories) {
    if (parents && !parents.has(group.name)) continue;
    const subs = group.subcategories?.length ? group.subcategories : [group];
    for (const sub of subs) {
      let key = slug(sub.name) || String(sub.id);
      if (seen.has(key)) key = `${key}-${sub.id}`;
      seen.add(key);
      result.push({ key, label: sub.name, parent: group.name });
    }
  }
  return result;
}

/** Auspraegungen einer Dimension in logischer Reihenfolge (aus /options, nie fest im Code) */
export function dimensionValues(dim: DimKey, options: Options | null): DimValue[] {
  if (dim === 'gewaltform') return CATEGORY_VALUES;
  if (!options) return [];
  switch (dim) {
    case 'unterkategorie':
      return subcategoryValues(options);
    case 'alter':
      return valuesFromOptions(options.age_groups);
    case 'geschlecht':
      return valuesFromOptions(options.genders);
    case 'plattform':
      return valuesFromOptions(options.platforms);
    case 'beziehung':
      return valuesFromOptions(options.perpetrator_relations);
    case 'zeitraum':
      // erst "dauert noch an", dann vergangene Zeitraeume von kurz nach lang
      return [ONGOING_VALUE, ...valuesFromOptions(options.time_since)];
  }
}

/** Ein Cluster der Wolke */
export interface Cluster {
  /** Kuerzel (Auspraegung oder "keine-angabe") */
  key: string;
  label: string;
  /** Kuerzel der Auspraegung (eine Liste, damit Gewaltform-Cluster ihre Farbe kennen) */
  members: string[];
  /** Geschichten-IDs (jede nur einmal) */
  ids: number[];
}

/**
 * Bildet die Cluster einer Dimension. Jede Auspraegung bleibt ein eigenes Cluster.
 * - valuesOf liefert die Kuerzel einer Geschichte (leer = "keine Angabe").
 * - Mehrfachwerte: die Geschichte steht in jedem passenden Cluster.
 * Reihenfolge: wie values, dann "keine Angabe". Leere Auspraegungen fehlen.
 */
export function buildClusters(ids: number[], valuesOf: (id: number) => string[], values: DimValue[]): Cluster[] {
  const known = new Set(values.map((v) => v.key));
  const groups = new Map<string, Set<number>>();
  for (const id of ids) {
    let keys = valuesOf(id).filter((k) => known.has(k));
    if (!keys.length) keys = [NO_ANSWER];
    for (const k of new Set(keys)) {
      if (!groups.has(k)) groups.set(k, new Set());
      groups.get(k)!.add(id);
    }
  }
  return [...values, { key: NO_ANSWER, label: 'keine Angabe' }]
    .filter((v) => groups.get(v.key)?.size)
    .map((v) => ({ key: v.key, label: v.label, members: [v.key], ids: [...groups.get(v.key)!] }));
}

/** Anteil als Text: "35 %", sehr kleine Anteile als "<1 %" */
export function percent(part: number, total: number): string {
  if (!total) return '0 %';
  const p = Math.round((part / total) * 100);
  return p === 0 && part > 0 ? '<1 %' : `${p} %`;
}

// ---------- Tastatur ----------

/** Geschichten in der Reihenfolge der Gruppen, jede nur einmal (fuer die Pfeiltasten) */
export function storyOrder(clusters: Cluster[]): number[] {
  return [...new Set(clusters.flatMap((c) => c.ids))];
}

/** Namen der Gruppen, in denen eine Geschichte liegt */
export function groupsOf(id: number, clusters: Cluster[]): string[] {
  return clusters.filter((c) => c.ids.includes(id)).map((c) => c.label);
}

// ---------- Schlagwoerter einer Geschichte ----------

/** Schlagwort: Gewaltform oder Unterkategorie (mit der Gewaltform, deren Farbe es traegt) */
export interface StoryTag {
  kind: 'category' | 'sub';
  label: string;
  category: string;
  key: string;
}

/** Gewaltformen einer Geschichte, jeweils gefolgt von ihren Unterkategorien */
export function storyTagsFor(categories: string[], subcategories: string[], options: Options | null): StoryTag[] {
  const values = subcategoryValues(options);
  const byLabel = new Map(values.map((v) => [v.label, v]));
  return categories.flatMap((category) => [
    { kind: 'category' as const, label: category, category, key: categoryKey(category) },
    ...subcategories
      .map((sub) => byLabel.get(sub))
      .filter((v): v is SubcategoryValue => !!v && v.parent === category)
      .map((v) => ({ kind: 'sub' as const, label: v.label, category, key: v.key })),
  ]);
}
