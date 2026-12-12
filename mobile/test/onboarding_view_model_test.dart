import 'package:covoit_campus/services/onboarding_storage.dart';
import 'package:covoit_campus/view_models/onboarding_view_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<OnboardingViewModel> creerViewModel() async {
    final vm = OnboardingViewModel(OnboardingStorage());
    await vm.init();
    return vm;
  }

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('premier lancement : la présentation doit être affichée', () async {
    final vm = await creerViewModel();

    expect(vm.doitAfficher, isTrue);
    expect(vm.pageCourante, 0);
  });

  test('continuer() avance puis termine sur le dernier écran', () async {
    final vm = await creerViewModel();

    for (var i = 1; i < OnboardingViewModel.nombrePages; i++) {
      expect(await vm.continuer(), isFalse);
      expect(vm.pageCourante, i);
    }
    expect(vm.estDernierePage, isTrue);
    expect(await vm.continuer(), isTrue);

    expect(vm.doitAfficher, isFalse);
  });

  test('terminer() est mémorisé pour les lancements suivants', () async {
    await (await creerViewModel()).terminer();

    final relance = await creerViewModel();

    expect(relance.doitAfficher, isFalse);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(OnboardingStorage.cle), isTrue);
  });

  test('changerPage() reste dans les bornes et notifie', () async {
    final vm = await creerViewModel();
    var notifications = 0;
    vm.addListener(() => notifications++);

    vm.changerPage(2);
    vm.changerPage(2); // même page : pas de notification
    vm.changerPage(99);

    expect(vm.pageCourante, OnboardingViewModel.nombrePages - 1);
    expect(notifications, 2);
  });

  test('demarrer() repart du premier écran', () async {
    final vm = await creerViewModel();
    vm.changerPage(3);

    vm.demarrer();

    expect(vm.pageCourante, 0);
  });
}
