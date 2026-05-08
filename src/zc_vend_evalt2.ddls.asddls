@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Vendor Rating Detail'
@Metadata.ignorePropagatedAnnotations: true
@Metadata: {
    allowExtensions: true
}

define view entity ZC_VEND_EVALT2
  as projection on ZI_VEND_EVALT2
{
  key lifnr,
  key gjahr,
  key monat,
      VendorName,
      score_1 as Score1,
      score_2 as Score2,
      score_3 as Score3,
      score_4 as Score4,
      score_5 as Score5,
      score_6 as Score6,
      erdat,
      erzet,
      ernam,
      timestamp,
      /* Associations */
      _Header : redirected to parent ZC_VEND_EVALT1
}
