import { HttpClient, HttpParams } from '@angular/common/http';
import { Injectable, InjectionToken, inject } from '@angular/core';
import { Observable } from 'rxjs';

/**
 * Anbindung ans Backend (FastAPI). Alle Aufrufe laufen ueber diesen Service.
 * Typen entsprechen den Antworten des Backends (siehe http://localhost:8000/docs).
 */

/** Adresse des Backends; in Tests oder beim Deployment per Provider ueberschreibbar */
export const API_URL = new InjectionToken<string>('API_URL', {
  providedIn: 'root',
  factory: () => 'http://localhost:8000',
});

// ---------- Formular ----------

export interface Option {
  id: number;
  name: string;
}

export interface CategoryOption extends Option {
  /** Glossar-Erklaerung (wird nur in der DB gepflegt) */
  description: string | null;
}

/** Hauptkategorie mit Unterkategorien. Gewaehlt werden die Unterkategorien;
 *  eine Hauptkategorie ohne Unterkategorien ("Sonstige") wird selbst gewaehlt. */
export interface CategoryGroup extends CategoryOption {
  subcategories: CategoryOption[];
}

export interface Options {
  genders: Option[];
  age_groups: Option[];
  perpetrator_relations: Option[];
  time_since: Option[];
  frequencies: Option[];
  help_sources: Option[];
  help_ratings: Option[];
  platforms: Option[];
  categories: CategoryGroup[];
}

export interface HelpOffer {
  id: number;
  name: string;
  url: string;
  description: string | null;
  /** Zielgruppe, z. B. "Kinder und Jugendliche" oder "Eltern"; null = fuer alle */
  audience?: string | null;
}

// ---------- Pruefen / Anonymisieren ----------

export interface Finding {
  field: 'text' | 'custom_category';
  /** PERSON, ORT, ORGANISATION, EMAIL, TELEFON, URL, HANDLE */
  type: string;
  text: string;
  start: number;
  end: number;
  /** Ersatz, z. B. "[PERSON]" */
  suggestion: string;
  /** true = wird beim Speichern ohnehin ersetzt (Mail, Telefon) */
  auto_masked: boolean;
}

export interface CheckWarning {
  code: string;
  message: string;
}

export interface SuggestedCategory {
  id: number;
  /** Unterkategorie (bzw. "Sonstige") */
  name: string;
  /** Hauptkategorie, z. B. "Cybermobbing" fuer "Beleidigung" */
  parent: string | null;
  matched_keywords: string[];
  rank: number;
}

export interface CheckResult {
  findings: Finding[];
  warnings: CheckWarning[];
  suggested_categories: SuggestedCategory[];
  ner_available: boolean;
}

export interface AnonymizeResult {
  text: string;
  replaced: Finding[];
  ner_available: boolean;
}

// ---------- Speichern / Loeschen ----------

export interface HelpAnswer {
  help_source_id: number;
  help_rating_id: number;
}

export interface StoryCreate {
  text: string;
  gender_id: number | null;
  age_group_id: number | null;
  perpetrator_relation_id: number | null;
  only_digital: boolean | null;
  ongoing: boolean | null;
  time_since_id: number | null;
  frequency_id: number | null;
  category_ids: number[];
  /** eigene Kategorie; gibt es sie schon (auch "doxing" fuer "Doxxing"), nimmt das Backend die vorhandene */
  custom_category: string | null;
  /** wohin eine neue eigene Kategorie gehoert: id einer Hauptkategorie, null = neue Hauptkategorie */
  custom_category_parent_id: number | null;
  help: HelpAnswer[];
  platform_ids: number[];
}

export interface StoryCreated {
  id: number;
  text: string;
  masked: boolean;
  /** Hauptkategorien */
  categories: string[];
  subcategories: string[];
  help_offers: HelpOffer[];
  /** wird nur einmal geliefert und muss der Person angezeigt werden */
  delete_code: string;
}

// ---------- Lesen ----------

export interface StorySummary {
  id: number;
  preview: string;
  created_on: string;
  categories: string[];
  subcategories: string[];
  platforms: string[];
}

/**
 * Filter fuer die Wolke (GET /stories/cloud). Mehrere IDs in einem Filter sind ODER-verknuepft,
 * verschiedene Filter UND-verknuepft. Leere Listen und null/undefined werden nicht gesendet.
 * Die Wolke nutzt sie, um die Werte je Gruppe abzufragen (siehe story-cloud.ts, loadDimension).
 */
export interface CloudFilters {
  platform_id?: number[];
  perpetrator_relation_id?: number[];
  gender_id?: number[];
  age_group_id?: number[];
  frequency_id?: number[];
  time_since_id?: number[];
  help_source_id?: number[];
  only_digital?: boolean | null;
  ongoing?: boolean | null;
}

/** Punkt der Wolke: nur id, Kategorien und Datum (der Text kommt erst beim Klick) */
export interface CloudPoint {
  id: number;
  /** Hauptkategorien: bestimmen die Wolke */
  categories: string[];
  subcategories: string[];
  created_on: string;
}

export interface StoryList {
  items: StorySummary[];
  total: number;
  limit: number;
  offset: number;
}

export interface StoryDetail {
  id: number;
  text: string;
  created_on: string;
  gender: string | null;
  age_group: string | null;
  perpetrator_relation: string | null;
  only_digital: boolean | null;
  ongoing: boolean | null;
  time_since: string | null;
  frequency: string | null;
  categories: string[];
  subcategories: string[];
  platforms: string[];
  help: { source: string; rating: string }[];
}

/** Hoechstens so viele Eintraege liefert GET /stories pro Seite */
export const MAX_PAGE_SIZE = 100;

@Injectable({ providedIn: 'root' })
export class Api {
  private readonly http = inject(HttpClient);
  private readonly url = inject(API_URL);

  /** Alle Antworten fuer das Formular (inkl. Kategorien mit Glossar) */
  options(): Observable<Options> {
    return this.http.get<Options>(`${this.url}/options`);
  }

  /** Text pruefen (Funde + Kategorie-Vorschlaege) oder nur die eigene Kategorie; speichert nichts */
  check(body: { text?: string; custom_category?: string }): Observable<CheckResult> {
    return this.http.post<CheckResult>(`${this.url}/stories/check`, body);
  }

  /** Alle Funde ersetzen ausser denen in keep (Fehlalarme); speichert nichts */
  anonymize(text: string, keep: string[]): Observable<AnonymizeResult> {
    return this.http.post<AnonymizeResult>(`${this.url}/stories/anonymize`, { text, keep });
  }

  /** Hilfsangebote zu Kategorien; ohne passende Angebote liefert das Backend alle */
  helpOffers(categoryIds: number[]): Observable<HelpOffer[]> {
    let params = new HttpParams();
    categoryIds.forEach((id) => (params = params.append('category_id', id)));
    return this.http.get<HelpOffer[]>(`${this.url}/help-offers`, { params });
  }

  /** Geschichte speichern und sofort veroeffentlichen */
  createStory(story: StoryCreate): Observable<StoryCreated> {
    return this.http.post<StoryCreated>(`${this.url}/stories`, story);
  }

  /** Geschichte mit dem Loesch-Code endgueltig loeschen (404 bei falschem Code) */
  deleteStory(deleteCode: string): Observable<{ deleted: boolean }> {
    return this.http.post<{ deleted: boolean }>(`${this.url}/stories/delete`, { delete_code: deleteCode });
  }

  /** Alle Punkte fuer die Wolke in einer Anfrage (ohne Text, deshalb klein), optional gefiltert */
  cloud(filters: CloudFilters = {}): Observable<CloudPoint[]> {
    let params = new HttpParams();
    for (const [key, value] of Object.entries(filters)) {
      if (Array.isArray(value)) {
        // mehrere Werte als ?platform_id=1&platform_id=3
        value.forEach((id) => (params = params.append(key, id)));
      } else if (typeof value === 'boolean') {
        params = params.set(key, value);
      }
    }
    return this.http.get<CloudPoint[]>(`${this.url}/stories/cloud`, { params });
  }

  /** Eine Seite der veroeffentlichten Geschichten mit Textvorschau, neueste zuerst */
  stories(limit = MAX_PAGE_SIZE, offset = 0): Observable<StoryList> {
    return this.http.get<StoryList>(`${this.url}/stories`, { params: { limit, offset } });
  }

  /** Eine vollstaendige Geschichte */
  story(id: number): Observable<StoryDetail> {
    return this.http.get<StoryDetail>(`${this.url}/stories/${id}`);
  }
}
