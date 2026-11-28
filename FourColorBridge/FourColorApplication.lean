import FourColorBridge.Core
import Solution

namespace FourColorBridge

universe u

/-- The geometric finite Four-Color Theorem using the pinned upstream map proof. -/
theorem fourColorGeometric : GraphNColorStatement.{u} 4 :=
  graphNColorStatement_of_mapNColorStatement FourColor.RealPlane.four_color

end FourColorBridge
