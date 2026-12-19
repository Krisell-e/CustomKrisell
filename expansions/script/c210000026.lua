-- Vanessa The Windsearcher Casual Assistant
-- ID: 210000025
local s,id=GetID()
function s.initial_effect(c)
	-- Invocación especial desde la mano + efecto secundario según carta enviada al GY
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(CATEGORY_SPECIAL_SUMMON+CATEGORY_TOGRAVE)
	e1:SetType(EFFECT_TYPE_IGNITION)
	e1:SetRange(LOCATION_HAND)
	e1:SetCountLimit(1,id)
	e1:SetCost(s.cost)
	e1:SetTarget(s.target)
	e1:SetOperation(s.operation)
	c:RegisterEffect(e1)
end

-- ===== Filtros =====
-- Monstruo "Windsearcher" o "Windsacred" en la mano (que se enviará al GY)
function s.costfilter(c)
	return c:IsMonster() and c:IsAbleToGraveAsCost()
		and (c:IsSetCard(0xDAF2) or c:IsSetCard(0xDAF3))
end

-- ===== COSTE =====
-- Revelar Vanessa (implícito por estar en mano activando) + revelar 1 Windsearcher/Windsacred
-- y enviar ESE monstruo al GY. Vanessa permanece en la mano.
function s.cost(e,tp,eg,ep,ev,re,r,rp,chk)
	local c=e:GetHandler()
	if chk==0 then
		return Duel.IsExistingMatchingCard(s.costfilter,tp,LOCATION_HAND,0,1,c)
	end
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_TOGRAVE)
	local g=Duel.SelectMatchingCard(tp,s.costfilter,tp,LOCATION_HAND,0,1,1,c)
	Duel.ConfirmCards(1-tp,g) -- se revela la carta seleccionada
	e:SetLabelObject(g:GetFirst())
	Duel.SendtoGrave(g,REASON_COST)
end

-- ===== TARGET =====
function s.target(e,tp,eg,ep,ev,re,r,rp,chk)
	local c=e:GetHandler()
	if chk==0 then
		return Duel.GetLocationCount(tp,LOCATION_MZONE)>0
			and c:IsCanBeSpecialSummoned(e,0,tp,false,false)
	end
	Duel.SetOperationInfo(0,CATEGORY_SPECIAL_SUMMON,c,1,0,0)
end

-- ===== OPERACIÓN =====
function s.operation(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	local sent=e:GetLabelObject() -- la carta enviada al GY como coste
	if not c:IsRelateToEffect(e) then return end
	if Duel.GetLocationCount(tp,LOCATION_MZONE)<=0 then return end

	-- Invocar a Vanessa desde la mano
	if Duel.SpecialSummon(c,0,tp,tp,false,false,POS_FACEUP)==0 then return end

	-- Chequear que todos los monstruos que controlas sean WIND
	if not s.allwind(tp) then return end
	if not sent then return end

	-- Determinar qué carta buscar en el Deck según lo que se envió al GY
	local summon_code=0
	if sent:IsSetCard(0xDAF3) then        -- Windsacred
		summon_code=210000020             -- Rexxo Vanguard of the Windsearchers
	elseif sent:IsSetCard(0xDAF2) then    -- Windsearcher
		summon_code=210000027             -- Boreas Artisan of the Winds
	end
	if summon_code==0 then return end

	-- Confirmar con el jugador (efecto opcional)
	if not Duel.SelectYesNo(tp,aux.Stringid(id,1)) then return end

	-- Buscar e Invocar Especialmente desde el Deck
	local sc=Duel.GetFirstMatchingCard(function(tc)
		return tc:IsCode(summon_code) and tc:IsCanBeSpecialSummoned(e,0,tp,false,false)
	end,tp,LOCATION_DECK,0,nil)
	if not sc then return end
	if Duel.GetLocationCount(tp,LOCATION_MZONE)<=0 then return end

	Duel.BreakEffect()
	Duel.SpecialSummon(sc,0,tp,tp,false,false,POS_FACEUP)
end

-- Comprueba que todos los monstruos que controlas sean de Atributo VIENTO
function s.allwind(tp)
	local g=Duel.GetMatchingGroup(aux.FaceupFilter(Card.IsMonster),tp,LOCATION_MZONE,0,nil)
	return #g>0 and g:FilterCount(Card.IsAttribute,nil,ATTRIBUTE_WIND)==#g
end