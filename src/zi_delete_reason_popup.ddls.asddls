define abstract entity ZI_Delete_Reason_Popup
{
  /* This section configures the user-facing label and the visual
     behavior of the input field on the dialog.
  */
  @EndUserText.label: 'Reason for deletion'

  /* This logic configures the field as a Multi-line Text area,
     allowing the user to enter long descriptive comments.
  */
  @UI.multiLineText: true

  /* This annotation configures the initial suggestion in the field,
     streamlining the user experience for common scenarios.
  */
  @UI.defaultValue: 'Wrong Information'

  /* This annotation enforces a strict validation rule,
     keeping the 'OK' button disabled until the user provides input.
  */
  @ObjectModel.mandatory: true

  /* This field configures the technical parameter that will be
     passed to the backend 'requestDelete' action logic.
  */
  key Reason : abap.string;
}
