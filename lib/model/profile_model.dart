enum VerificationStatus {
  notSubmitted('Not submitted'),
  pending('Pending'),
  verified('Verified'),
  rejected('Rejected');

  const VerificationStatus(this.label);
  final String label;
}

/// The five profile types, in the order they are shown.
const profileRoles = [
  'Commuter',
  'Student',
  'Senior Citizen',
  'Person with disability',
  'Conductor / Driver',
];

/// These profiles must upload an ID photo; Commuter needs none.
const rolesNeedingId = {
  'Student',
  'Senior Citizen',
  'Person with disability',
  'Conductor / Driver',
};

/// What a 'Conductor / Driver' profile actually does on the vehicle.
const staffRoles = ['Driver', 'Conductor'];
