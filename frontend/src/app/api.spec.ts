import { TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { Api } from './api';

describe('Api.cloud', () => {
  let api: Api;
  let http: HttpTestingController;

  beforeEach(() => {
    TestBed.configureTestingModule({ providers: [provideHttpClient(), provideHttpClientTesting()] });
    api = TestBed.inject(Api);
    http = TestBed.inject(HttpTestingController);
  });

  afterEach(() => http.verify());

  it('sendet ohne Filter keine Parameter', () => {
    api.cloud().subscribe();
    http.expectOne('http://localhost:8000/stories/cloud').flush([]);
  });

  it('haengt mehrere IDs einzeln an und laesst leere Filter weg', () => {
    api.cloud({ platform_id: [1, 3], perpetrator_relation_id: [], ongoing: true, only_digital: null }).subscribe();
    http.expectOne('http://localhost:8000/stories/cloud?platform_id=1&platform_id=3&ongoing=true').flush([]);
  });

  it('sendet false als Wert', () => {
    api.cloud({ only_digital: false }).subscribe();
    http.expectOne('http://localhost:8000/stories/cloud?only_digital=false').flush([]);
  });
});
