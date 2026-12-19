-- Boreas Artisan of the Winds
-- ID: 210000027
local s,id=GetID()
local SET_WINDSACRED=0xDAF3

function s.initial_effect(c)
	-- Efecto 1: Enviar esta carta al GY desde mano/campo, equipar 1 Windsacred del Deck
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(CATEGORY_TOGRAVE+CATEGORY_EQUIP)
	e1:SetType(EFFECT_TYPE_IGNITION)
	e1:SetRange(LOCATION_HAND+LOCATION_MZONE)
	e1:SetCountLimit(1,id)  -- HOPT compartido
	e1:SetCost(s.cost1)
	e1:SetTarget(s.target1)
	e1:SetOperation(s.operation1)
	c:RegisterEffect(e1)

	-- Efecto 2: Si un Synchro WIND es Invocado Especialmente,
	-- desterrar esta carta del GY para equipar 1 Windsacred del GY
	local e2=Effect.CreateEffect(c)
	e2:SetDescription(aux.Stringid(id,1))
	e2:SetCategory(CATEGORY_EQUIP+CATEGORY_REMOVE)
	e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_O)
	e2:SetCode(EVENT_SPSUMMON_SUCCESS)
	e2:SetProperty(EFFECT_FLAG_DELAY)
	e2:SetRange(LOCATION_GRAVE)
	e2:SetCountLimit(1,id)  -- HOPT compartido con el Efecto 1
	e2:SetCondition(s.spcon2)
	e2:SetCost(aux.bfgcost)
	e2:SetTarget(s.target2)
	e2:SetOperation(s.operation2)
	c:RegisterEffect(e2)
end

-- ============================================
-- EFECTO 1
-- ============================================

function s.eqfilter1(c)
	return c:IsSetCard(SET_WINDSACRED) and c:IsMonster()
		and c:IsAbleToChangeControler()
		and not c:IsForbidden()
end

function s.eqtgfilter(c,e,tp)
	return c:IsFaceup() and c:IsAttribute(ATTRIBUTE_WIND)
		and c:IsControler(tp)
		and not c:IsImmuneToEffect(e)
end

function s.cost1(e,tp,eg,ep,ev,re,r,rp,chk)
	local c=e:GetHandler()
	if chk==0 then return c:IsAbleToGraveAsCost() end
	Duel.SendtoGrave(c,REASON_COST)
end

function s.target1(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
	if chkc then
		return chkc:IsLocation(LOCATION_MZONE) and chkc:IsControler(tp)
			and s.eqtgfilter(chkc,e,tp)
	end
	if chk==0 then
		return Duel.IsExistingTarget(s.eqtgfilter,tp,LOCATION_MZONE,0,1,nil,e,tp)
			and Duel.IsExistingMatchingCard(s.eqfilter1,tp,LOCATION_DECK,0,1,nil)
			and Duel.GetLocationCount(tp,LOCATION_SZONE)>0
	end
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_EQUIP)
	Duel.SelectTarget(tp,s.eqtgfilter,tp,LOCATION_MZONE,0,1,1,nil,e,tp)
	Duel.SetOperationInfo(0,CATEGORY_EQUIP,nil,1,tp,LOCATION_DECK)
end

function s.operation1(e,tp,eg,ep,ev,re,r,rp)
	local tc=Duel.GetFirstTarget()
	if not tc or not tc:IsRelateToEffect(e) or tc:IsFacedown() then return end
	if Duel.GetLocationCount(tp,LOCATION_SZONE)<=0 then return end

	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_EQUIP)
	local g=Duel.SelectMatchingCard(tp,s.eqfilter1,tp,LOCATION_DECK,0,1,1,nil)
	local ec=g:GetFirst()
	if not ec then return end

	s.doequip(e,tp,ec,tc)
end

-- ============================================
-- EFECTO 2
-- ============================================

-- Condición: se ha Invocado Especialmente un Monstruo de Sincronía de VIENTO
function s.spcon2(e,tp,eg,ep,ev,re,r,rp)
	return eg:IsExists(function(sc)
		return sc:IsType(TYPE_SYNCHRO)
			and sc:IsAttribute(ATTRIBUTE_WIND)
			and sc:IsFaceup()
	end, 1, nil)
end

function s.eqfilter2(c)
	return c:IsSetCard(SET_WINDSACRED) and c:IsMonster()
		and c:IsAbleToChangeControler()
		and not c:IsForbidden()
end

function s.eqtgfilter2(c,e,tp)
	return c:IsFaceup() and c:IsAttribute(ATTRIBUTE_WIND)
		and c:IsType(TYPE_SYNCHRO)
		and c:IsControler(tp)
		and not c:IsImmuneToEffect(e)
end

function s.target2(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
	if chkc then
		return chkc:IsLocation(LOCATION_MZONE) and chkc:IsControler(tp)
			and s.eqtgfilter2(chkc,e,tp)
	end
	if chk==0 then
		return Duel.IsExistingTarget(s.eqtgfilter2,tp,LOCATION_MZONE,0,1,nil,e,tp)
			and Duel.IsExistingMatchingCard(s.eqfilter2,tp,LOCATION_GRAVE,0,1,nil)
			and Duel.GetLocationCount(tp,LOCATION_SZONE)>0
	end
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_EQUIP)
	Duel.SelectTarget(tp,s.eqtgfilter2,tp,LOCATION_MZONE,0,1,1,nil,e,tp)
	Duel.SetOperationInfo(0,CATEGORY_EQUIP,nil,1,tp,LOCATION_GRAVE)
end

function s.operation2(e,tp,eg,ep,ev,re,r,rp)
	local tc=Duel.GetFirstTarget()
	if not tc or not tc:IsRelateToEffect(e) or tc:IsFacedown() then return end
	if Duel.GetLocationCount(tp,LOCATION_SZONE)<=0 then return end

	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_EQUIP)
	local g=Duel.SelectMatchingCard(tp,s.eqfilter2,tp,LOCATION_GRAVE,0,1,1,nil)
	local ec=g:GetFirst()
	if not ec then return end

	s.doequip(e,tp,ec,tc)
end

-- ============================================
-- FUNCIÓN AUXILIAR
-- ============================================
function s.doequip(e,tp,ec,target)
	local c=e:GetHandler()
	if not Duel.Equip(tp,ec,target,true) then return end

	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetCode(EFFECT_EQUIP_LIMIT)
	e1:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
	e1:SetValue(s.eqlimit)
	e1:SetReset(RESET_EVENT+RESETS_STANDARD)
	e1:SetLabelObject(target)
	ec:RegisterEffect(e1)
end

function s.eqlimit(e,c)
	return c==e:GetLabelObject()
end