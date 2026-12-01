class AppointmentModel {
  final String id;
  final String hospitalId;
  final String hospitalName;
  final String hospitalAddress;
  final DateTime date;
  final String timeSlot;
  final String donorName;
  final String bloodGroup;
  final String status; // "Confirmed", "Completed", "Cancelled"

  const AppointmentModel({
    required this.id,
    required this.hospitalId,
    required this.hospitalName,
    required this.hospitalAddress,
    required this.date,
    required this.timeSlot,
    required this.donorName,
    required this.bloodGroup,
    this.status = 'Confirmed',
  });
}
