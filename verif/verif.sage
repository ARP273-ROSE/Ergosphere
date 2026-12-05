# Contrôles indépendants (SageMath) des formules du cœur. Lancer : sage verif/verif.sage
# (La nullité du tenseur de Ricci de la métrique de Kerr-Schild est contrôlée dans les tests Rust,
#  par dérivation automatique : le calcul symbolique complet dépasse dix minutes ici.)
a = 9/10
# 2. Orbite de photons équatoriale de Kerr : b = 3 sqrt(r_ph) ∓ a, contre b = −(r³ − 3r² + a²(r+1))/(a(r−1)).
for signe in (1, -1):
    rph = 2*(1 + cos(2/3*arccos(-signe*a)))
    b_gen = -(rph^3 - 3*rph^2 + a^2*(rph + 1))/(a*(rph - 1))
    b_simple = signe*(3*sqrt(rph) - signe*a)
    print("b photons :", N(b_gen), N(b_simple)); assert abs(N(b_gen - b_simple)) < 1e-12

# 3. Voyage à 1 g vers Andromède (2,5 millions d'années-lumière), avec retournement.
c = 299792458; g0 = 980665/100000; an = 36525/100*86400
d = 25*10^5*c*an
tau = 2*c/g0*arccosh(1 + g0*d/(2*c^2))
print("Andromède à 1 g, années à bord :", N(tau/an, digits=12))
print("Centre galactique (26 996 al) :", N(2*c/g0*arccosh(1 + g0*26996*c*an/(2*c^2))/an, digits=12))
print("Proxima (4,2465 al) :", N(2*c/g0*arccosh(1 + g0*42465/10000*c*an/(2*c^2))/an, digits=12))

# 4. Précession géodétique par orbite circulaire (r = 8 M) : 2π(1 − sqrt(1 − 3M/r)).
print("Précession géodétique, r = 8 M (rad) :", N(2*pi*(1 - sqrt(1 - 3/8)), digits=12))
# 5. Déviation de la lumière au second ordre, b = 100 M.
print("Déviation b = 100 M (rad) :", N(4/100 + 15*pi/4/100^2, digits=12))
