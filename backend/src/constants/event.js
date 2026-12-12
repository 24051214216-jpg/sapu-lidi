// Status kegiatan diturunkan dari "mulaiAt"/"selesaiAt".
// Tabel public."Event" tidak memiliki kolom status.
export const EVENT_STATUS = Object.freeze({
  AKAN_DATANG: 'AKAN_DATANG',
  BERLANGSUNG: 'BERLANGSUNG',
  SELESAI: 'SELESAI',
});

export const EVENT_STATUS_VALUES = Object.freeze(Object.values(EVENT_STATUS));

export const EVENT_STATUS_LABEL = Object.freeze({
  AKAN_DATANG: 'Akan Datang',
  BERLANGSUNG: 'Berlangsung',
  SELESAI: 'Selesai',
});
